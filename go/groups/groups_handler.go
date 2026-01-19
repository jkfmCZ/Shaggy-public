package groups

import (
	"log"
	"net/http"
	"shaggy-backend/db"
	"shaggy-backend/models"
	"shaggy-backend/utils"
	"time"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"
)

type GroupMemberInfo struct {
	ID     uint   `json:"id"`
	Name   string `json:"name"`
	Avatar string `json:"avatar"`
}

type GroupCardResponse struct {
	ID              uint              `json:"id"`
	Name            string            `json:"name"`
	Description     string            `json:"description"`
	Members         []GroupMemberInfo `json:"members"`
	ImageURL        string            `json:"image_url"`
	MemberCount     int64             `json:"memberCount"`
	LastEventDate   *time.Time        `json:"lastEventDate"`
	CreatedByUserID uint              `json:"created_by_user_id"`
}

type LeaderboardEntry struct {
	User  models.User `json:"user"`
	Score int         `json:"score"`
	Role  string      `json:"role"`
}

// GET /api/groups/:id/leaderboard
func HandleGetGroupLeaderboard(c *gin.Context) {
	groupIDStr := c.Param("id")
	gormDB := db.ConnectDB()

	var members []models.GroupMember
	if err := gormDB.Preload("User").
		Where("group_id = ?", groupIDStr).
		Order("points desc").
		Find(&members).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Group members not found"})
		return
	}

	var results []LeaderboardEntry

	for _, member := range members {
		results = append(results, LeaderboardEntry{
			User:  member.User,
			Score: member.Points,
			Role:  string(member.Role),
		})
	}

	c.JSON(http.StatusOK, results)
}

func HandleGetMyGroups(c *gin.Context) {
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	var myGroupIDs []uint
	gormDB.Model(&models.GroupMember{}).Where("user_id = ?", loggedInUser.ID).Pluck("group_id", &myGroupIDs)

	if len(myGroupIDs) == 0 {
		c.JSON(http.StatusOK, []GroupCardResponse{})
		return
	}

	var myGroups []models.Group
	gormDB.Where("id IN ?", myGroupIDs).Find(&myGroups)

	var responseData []GroupCardResponse

	for _, group := range myGroups {

		var memberCount int64
		gormDB.Model(&models.GroupMember{}).Where("group_id = ?", group.ID).Count(&memberCount)

		var membersInfo []GroupMemberInfo
		gormDB.Model(&models.User{}).
			Select("users.id, CONCAT(users.first_name, ' ', users.last_name) as name, users.picture_url as avatar").
			Joins("JOIN group_members ON group_members.user_id = users.id").
			Where("group_members.group_id = ?", group.ID).
			Limit(5).
			Scan(&membersInfo)

		var lastEvent models.Event
		var lastEventDate *time.Time

		result := gormDB.Where("group_id = ?", group.ID).Order("date desc").First(&lastEvent)
		if result.Error == nil {
			lastEventDate = &lastEvent.Date
		}

		responseCard := GroupCardResponse{
			ID:              group.ID,
			Name:            group.Name,
			Description:     group.Description,
			Members:         membersInfo,
			ImageURL:        group.ImageURL,
			MemberCount:     memberCount,
			LastEventDate:   lastEventDate,
			CreatedByUserID: group.CreatedByUserID,
		}

		responseData = append(responseData, responseCard)
	}

	c.JSON(http.StatusOK, responseData)
	log.Println(responseData)
}

func HandleCreateGroup(c *gin.Context) {

	userCtx, exists := c.Get("user")
	if !exists {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "User context not found"})
		return
	}
	loggedInUser := userCtx.(models.User)

	imageURL, err := utils.UploadImageToMinIO(c, "group_image", "group-images")
	if err != nil {
		log.Printf("Chyba při uploadu obrázku: %v", err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Chyba při nahrávání obrázku"})
		return
	}

	name := c.PostForm("name")
	description := c.PostForm("description")

	if name == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Group name is required"})
		return
	}

	gormDB := db.ConnectDB()

	newGroup := models.Group{
		Name:            name,
		Description:     description,
		CreatedByUserID: loggedInUser.ID,
		ImageURL:        imageURL,
	}

	if err := gormDB.Create(&newGroup).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create group", "details": err.Error()})
		return
	}

	newMember := models.GroupMember{
		UserID:  loggedInUser.ID,
		GroupID: newGroup.ID,
		Role:    models.RoleAdmin,
	}

	if err := gormDB.Create(&newMember).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Group created, but failed to add creator as member", "details": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, newGroup)
}

func HandleEditGroup(c *gin.Context) {
	groupID := c.Param("id")
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	var group models.Group
	if err := gormDB.First(&group, groupID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Group not found"})
		return
	}

	var membership models.GroupMember
	err := gormDB.Where("user_id = ? AND group_id = ? AND role = ?",
		loggedInUser.ID,
		group.ID,
		models.RoleAdmin,
	).First(&membership).Error

	if err != nil {
		c.JSON(http.StatusForbidden, gin.H{"error": "Permission denied: You are not an admin of this group"})
		return
	}

	imageURL, err := utils.UploadImageToMinIO(c, "group_image", "group-images")
	if err != nil {
		log.Printf("Chyba při uploadu obrázku: %v", err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Chyba při nahrávání obrázku"})
		return
	}

	name := c.PostForm("name")
	description := c.PostForm("description")

	updates := map[string]interface{}{
		"name":        name,
		"description": description,
	}

	if imageURL != "" {

		// TODO:smazat starý obrázek z MinIO
		updates["image_url"] = imageURL
	}

	gormDB.Model(&group).Updates(updates)

	c.JSON(http.StatusOK, group)
}

// DELETE /api/groups/:id/leave
func HandleLeaveGroup(c *gin.Context) {
	groupID := c.Param("id")
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	var membership models.GroupMember
	err := gormDB.Where("user_id = ? AND group_id = ?",
		loggedInUser.ID,
		groupID,
	).First(&membership).Error

	if err != nil {
		if err == gorm.ErrRecordNotFound {
			c.JSON(http.StatusNotFound, gin.H{"error": "You are not a member of this group"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database error", "details": err.Error()})
		return
	}

	if err := gormDB.Delete(&membership).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to leave group", "details": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "successfully left group"})
}
