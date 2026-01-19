package google_auth

import (
	"encoding/json"
	"io/ioutil"
	"net/http"
	"shaggy-backend/db"
	"shaggy-backend/models"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

func HandleGoogleLogin(c *gin.Context) {
	db := db.ConnectDB()

	var requestBody struct {
		Token    string `json:"token"`
		FullName string `json:"full_name"`
		Email    string `json:"email"`
		PhotoURL string `json:"photo_url"`
	}
	if err := c.BindJSON(&requestBody); err != nil {
		c.JSON(400, gin.H{"error": "Neplatný požadavek. Chybí 'token'."})
		return
	}

	const userInfoUrl = "https://www.googleapis.com/oauth2/v2/userinfo"
	req, _ := http.NewRequest("GET", userInfoUrl, nil)
	req.Header.Set("Authorization", "Bearer "+requestBody.Token)

	client := &http.Client{}
	resp, err := client.Do(req)
	if err != nil {
		c.JSON(500, gin.H{"error": "Chyba při volání Google API.", "details": err.Error()})
		return
	}
	defer resp.Body.Close()

	if resp.StatusCode != 200 {
		c.JSON(401, gin.H{"error": "Neplatný Google token.", "status": resp.Status})
		return
	}

	body, _ := ioutil.ReadAll(resp.Body)
	var userInfo models.GoogleUserInfo
	if err := json.Unmarshal(body, &userInfo); err != nil {
		c.JSON(500, gin.H{"error": "Chyba při čtení dat od Googlu."})
		return
	}

	userData := models.User{
		GoogleID:   userInfo.GoogleID,
		Email:      userInfo.Email,
		FirstName:  userInfo.FirstName,
		LastName:   userInfo.LastName,
		Name:       userInfo.Name,
		PictureURL: userInfo.Picture,
	}
	Session_Token := uuid.New().String()
	expiresAt := time.Now().Add(30 * 24 * time.Hour)

	var user models.User

	err = db.Where("google_id = ?", userData.GoogleID).First(&user).Error

	if err == nil {

		user.Session_Token = Session_Token
		user.TokenExpiresAt = expiresAt
		user.FirstName = userData.FirstName
		user.LastName = userData.LastName
		user.PictureURL = userData.PictureURL
		user.Name = userData.Name

		if err := db.Save(&user).Error; err != nil {
			c.JSON(500, gin.H{"error": "Chyba při aktualizaci tokenu", "details": err.Error()})
			return
		}
	} else {

		userData.Session_Token = Session_Token
		userData.TokenExpiresAt = expiresAt

		if err := db.Create(&userData).Error; err != nil {
			c.JSON(500, gin.H{"error": "Chyba při vytváření uživatele", "details": err.Error()})
			return
		}
		user = userData
	}

	c.JSON(200, gin.H{
		"token": user.Session_Token,
		"user":  user,
	})
}
