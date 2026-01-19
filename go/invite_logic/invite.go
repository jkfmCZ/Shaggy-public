package invite

import (
	"fmt"
	"net/http"
	"os"
	"shaggy-backend/db"
	"shaggy-backend/models"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
)

func HandleJoinGroup(c *gin.Context) {
	groupID := c.Param("id")

	userCtx, exists := c.Get("user")
	if !exists {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "User not authenticated"})
		return
	}
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	// 1. Kontrola: Existuje skupina?
	var group models.Group
	if err := gormDB.First(&group, groupID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Group not found"})
		return
	}
	// var membership models.GroupMember
	// err := gormDB.Where("user_id = ? AND group_id = ?",
	// 	loggedInUser.ID,
	// 	groupID,
	// 	// models.RoleAdmin, //
	// ).First(&membership).Error

	// if err != nil {
	// 	if err == gorm.ErrRecordNotFound {
	// 		// Záznam nenašel = není admin
	// 		c.JSON(http.StatusForbidden, gin.H{"error": "Permission denied: You are not an admin of this group"})
	// 		return
	// 	}

	// 	c.JSON(http.StatusInternalServerError, gin.H{"error": "Database error checking permissions", "details": err.Error()})
	// 	return
	// }

	var count int64
	gormDB.Model(&models.GroupMember{}).Where("group_id = ? AND user_id = ?", group.ID, loggedInUser.ID).Count(&count)

	if count > 0 {

		c.JSON(http.StatusOK, gin.H{
			"message": "Already a member",
			"group":   group,
		})
		return
	}

	newMember := models.GroupMember{
		GroupID:    group.ID,
		UserID:     loggedInUser.ID,
		PictureURL: loggedInUser.PictureURL,
		Role:       "member",
		JoinedAt:   time.Now(),
	}

	if err := gormDB.Create(&newMember).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to join group", "details": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "Successfully joined group",
		"group":   group,
	})
}

func HandleJoinLandingPage(c *gin.Context) {
	inviteID := c.Param("id")

	_ = godotenv.Load()
	baseURL := os.Getenv("URL")
	if baseURL == "" {
		baseURL = "https://shaggy-app.eu"
	}

	gormDB := db.ConnectDB()
	var group models.Group
	var groupName string

	if err := gormDB.Select("name").First(&group, "id = ?", inviteID).Error; err != nil {

		groupName = "Neznámá skupina"
	} else {

		groupName = group.Name
	}

	targetLink := fmt.Sprintf("%s/#/invite/%s", baseURL, inviteID)

	c.HTML(http.StatusOK, "index.html", gin.H{
		"Title":       "Pozvánka: " + groupName,
		"Description": "Byl jsi pozván do skupiny " + groupName + ". Klikni a přidej se!",
		"OgTitle":     "Byl jsi pozván do skupiny " + groupName,
		"Image":       baseURL + "/icons/og-image.png",
		"Url":         targetLink,
		"GroupName":   groupName,
	})
}

//  ANDROID VER

func HandleAssetLinks(c *gin.Context) {
	c.JSON(http.StatusOK, []gin.H{
		{
			"relation": []string{"delegate_permission/common.handle_all_urls"},
			"target": gin.H{
				"namespace":    "android_app",
				"package_name": "com.example.shg2",
				"sha256_cert_fingerprints": []string{
					"39:75:E0:A7:41:79:0A:3B:43:60:76:2F:C0:38:BB:4F:43:33:56:CB:CC:B0:81:98:F4:5A:C9:3A:92:85:3E:6D",
				},
			},
		},
	})
}
