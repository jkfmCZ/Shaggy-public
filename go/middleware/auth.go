// middleware/auth.go
package middleware

import (

	// 👈 Přidej import

	"net/http"
	"shaggy-backend/db"
	"shaggy-backend/models"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
)

// func AuthMiddleware() gin.HandlerFunc {
// 	return func(c *gin.Context) {
// 		authHeader := c.GetHeader("Authorization")
// 		if authHeader == "" {
// 			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "Chybí Authorization hlavička"})
// 			return
// 		}

// 		parts := strings.Split(authHeader, " ")
// 		if len(parts) != 2 || parts[0] != "Bearer" {
// 			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "Hlavička má špatný formát"})
// 			return
// 		}
// 		accessToken := parts[1]

// 		// --- Ověření tokenu u Googlu ---
// 		userInfo, err := validateAccessToken(accessToken)
// 		if err != nil {
// 			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "Neplatný Google token", "details": err.Error()})
// 			return
// 		}

// 		if gormDB == nil {
// 			gormDB = db.ConnectDB() // Připojení k DB
// 		}

// 		var user models.User
// 		if err := gormDB.Where("google_id = ?", userInfo.GoogleID).First(&user).Error; err != nil {
// 			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "Uživatel nenalezen v DB"})
// 			return
// 		}

// 		// Uložíme uživatele do kontextu
// 		c.Set("user", user)
// 		c.Next()
// 	}
// }

// func validateAccessToken(token string) (*models.GoogleUserInfo, error) {
// 	const userInfoUrl = "https://www.googleapis.com/oauth2/v2/userinfo"

// 	req, err := http.NewRequest("GET", userInfoUrl, nil)
// 	if err != nil {
// 		return nil, err
// 	}
// 	req.Header.Set("Authorization", "Bearer "+token)

// 	client := &http.Client{}
// 	resp, err := client.Do(req)
// 	if err != nil {
// 		return nil, err
// 	}
// 	defer resp.Body.Close()

// 	if resp.StatusCode != 200 {
// 		return nil, fmt.Errorf("google vrátil status: %s", resp.Status)
// 	}

// 	body, err := ioutil.ReadAll(resp.Body)
// 	if err != nil {
// 		return nil, err
// 	}

// 	var userInfo models.GoogleUserInfo
// 	if err := json.Unmarshal(body, &userInfo); err != nil {
// 		return nil, err
// 	}

// 	return &userInfo, nil
// }

func AuthMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {

		authHeader := c.GetHeader("Authorization")
		if authHeader == "" {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "Chybí Authorization hlavička"})
			return
		}

		parts := strings.Split(authHeader, " ")
		if len(parts) != 2 || parts[0] != "Bearer" {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "Hlavička má špatný formát"})
			return
		}

		sessionToken := parts[1]

		dbConn := db.ConnectDB()
		var user models.User

		// SQL: SELECT * FROM users WHERE session_token = '...' AND token_expires_at > NOW()
		result := dbConn.Where("session_token = ? AND token_expires_at > ?", sessionToken, time.Now()).First(&user)

		if result.Error != nil {

			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "Neplatný nebo expirovaný session token"})
			return
		}

		c.Set("user", user)
		c.Set("userID", user.ID)
		c.Next()
	}
}
