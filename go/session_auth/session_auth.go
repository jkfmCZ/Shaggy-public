package sessionauth

import (
	"shaggy-backend/db"
	"shaggy-backend/models"
	"time"

	"github.com/gin-gonic/gin"
)

func AuthorizateToken(c *gin.Context) {
	db := db.ConnectDB()
	token := c.GetHeader("Authorization")
	if len(token) > 7 && token[:7] == "Bearer " {
		token = token[7:]
	} else {

		c.JSON(401, gin.H{"error": "Chybí Authorization header"})
		return
	}

	var user models.User
	// result := db.Where(models.User{Session_Token: requestBody.Session_Token}).First

	result := db.Where("session_token = ? AND token_expires_at > ?", token, time.Now()).First(&user)

	if result.Error != nil {

		c.JSON(401, gin.H{"error": "Token je neplatný nebo expiroval."})
		return
	}

	c.JSON(200, gin.H{
		"message": "Session validní",
		"user":    user,
	})

}
