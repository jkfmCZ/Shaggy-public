package members

import (
	"fmt"
	"log"
	"net/http"
	"shaggy-backend/db"
	"shaggy-backend/models"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"
)

type GroupMemberResponse struct {
	ID   uint   `json:"id"` // User ID
	Name string `json:"name"`

	Avatar string      `json:"avatar"`
	Role   models.Role `json:"role"`
}
type GroupMem struct {
	Name   string `json:"name"`
	Avatar string `json:"avatar"`
}

func HandleGetMembers(c *gin.Context) {
	groupID := c.Param("id")

	gormDB := db.ConnectDB()
	var members []GroupMemberResponse

	err := gormDB.Model(&models.User{}).
		Select("users.id, CONCAT(users.first_name, ' ', users.last_name) as name, users.picture_url as avatar, group_members.role").
		Joins("JOIN group_members ON group_members.user_id = users.id").
		Where("group_members.group_id = ?", groupID).
		Scan(&members).Error

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not fetch members", "details": err.Error()})
		return
	}

	c.JSON(http.StatusOK, members)
	log.Println(members)
}

// func GetGroupMem(c *gin.Context){
// 		groupID := c.Param("id")

// 	gormDB := db.ConnectDB()
// 	var members []GroupMem

// 	// Spojíme tabulky users a group_members
// 	err := gormDB.Model(&models.User{}).
// 		Select("users.id, CONCAT(users.first_name, ' ', users.last_name) as name, users.picture_url as avatar").
// 		Joins("JOIN group_members ON group_members.user_id = users.id").
// 		Where("group_members.group_id = ?", groupID).
// 		Scan(&members).Error

// 	if err != nil {
// 		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not fetch members", "details": err.Error()})
// 		return
// 	}

// 	return len(members), members.Avatar
// }

func KickMember(c *gin.Context) {

	groupID := c.Param("id")
	subjectID := c.Param("memberID")
	gormDB := db.ConnectDB()
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)

	if fmt.Sprintf("%d", loggedInUser.ID) == subjectID {
		c.JSON(http.StatusBadRequest, gin.H{"error": "You cannot kick yourself. Use 'Leave Group' instead."})
		return
	}

	var membership models.GroupMember
	err := gormDB.Where("user_id = ? AND group_id = ? AND role = ?",
		loggedInUser.ID,
		groupID,
		models.RoleAdmin,
	).First(&membership).Error

	if err != nil {
		if err == gorm.ErrRecordNotFound {

			c.JSON(http.StatusForbidden, gin.H{"error": "Permission denied: You are not an admin of this group"})
			return
		}

		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database error checking permissions", "details": err.Error()})
		return
	}

	var member models.GroupMember
	err = gormDB.Where("user_id = ? AND group_id = ?",
		subjectID,
		groupID).First(&member).Error

	if err != nil {
		if err == gorm.ErrRecordNotFound {
			c.JSON(http.StatusNotFound, gin.H{"error": "User is not a member of this group"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database error finding member", "details": err.Error()})
		return
	}
	if err := gormDB.Delete(&member).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to kick user", "details": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "user kicked successfully"})
}

func PromoteM(c *gin.Context) {

	groupID := c.Param("id")
	subjectID := c.Param("memberID")
	gormDB := db.ConnectDB()
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)

	if fmt.Sprintf("%d", loggedInUser.ID) == subjectID {
		c.JSON(http.StatusBadRequest, gin.H{"error": "You cannot promote yourself."})
		return
	}

	var groupInfo models.Group
	err := gormDB.Where("created_by_user_id = ? AND id = ?",
		loggedInUser.ID,
		groupID,
	).First(&groupInfo).Error

	if err != nil {
		if err == gorm.ErrRecordNotFound {

			c.JSON(http.StatusForbidden, gin.H{"error": "Permission denied: You are not the creator of this group = cant promote"})
			return
		}

		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database error checking permissions", "details": err.Error()})
		return
	}

	var member models.GroupMember
	err = gormDB.Where("user_id = ? AND group_id = ?",
		subjectID,
		groupID).First(&member).Error

	if err != nil {
		if err == gorm.ErrRecordNotFound {
			c.JSON(http.StatusNotFound, gin.H{"error": "User is not a member of this group"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database error finding member", "details": err.Error()})
		return
	}
	if err := gormDB.Model(&member).Update("role", models.RoleAdmin).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to promote user", "details": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "user promoted to admin"})
}

func DemoteM(c *gin.Context) {

	groupID := c.Param("id")
	subjectID := c.Param("memberID")
	gormDB := db.ConnectDB()
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)

	if fmt.Sprintf("%d", loggedInUser.ID) == subjectID {
		c.JSON(http.StatusBadRequest, gin.H{"error": "You cannot demote yourself."})
		return
	}

	var groupInfo models.Group
	err := gormDB.Where("created_by_user_id = ? AND id = ?",
		loggedInUser.ID,
		groupID,
	).First(&groupInfo).Error

	if err != nil {
		if err == gorm.ErrRecordNotFound {

			c.JSON(http.StatusForbidden, gin.H{"error": "Permission denied: You are not the creator of this group = cant demote"})
			return
		}

		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database error checking permissions", "details": err.Error()})
		return
	}

	var member models.GroupMember
	err = gormDB.Where("user_id = ? AND group_id = ?",
		subjectID,
		groupID).First(&member).Error

	if err != nil {
		if err == gorm.ErrRecordNotFound {
			c.JSON(http.StatusNotFound, gin.H{"error": "User is not a member of this group"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database error finding member", "details": err.Error()})
		return
	}
	if err := gormDB.Model(&member).Update("role", models.RoleMember).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to demote user", "details": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "user demoted"})
}
