package main

import (
	"log"
	"net/http"
	"shaggy-backend/event"
	"shaggy-backend/google_auth"
	"shaggy-backend/groups"
	invite "shaggy-backend/invite_logic"
	"shaggy-backend/members"
	"shaggy-backend/middleware"
	"shaggy-backend/places"
	sessionauth "shaggy-backend/session_auth"
	"shaggy-backend/storage"
	"time"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
)

func main() {

	r := gin.Default()
	r.LoadHTMLGlob("templates/*.html")
	r.StaticFile("/favicon.png", "./templates/favicon.png")
	r.StaticFile("/manifest.json", "./templates/manifest.json")

	r.Static("/icons", "./templates/icons")
	err := godotenv.Load()
	if err != nil {
		log.Println("error in .env.")
	}
	storage.InitMinIO()

	//cors
	r.Use(cors.New(cors.Config{

		AllowOriginFunc: func(origin string) bool {
			return true
		},

		AllowMethods:     []string{"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"},
		AllowHeaders:     []string{"Origin", "Content-Type", "Accept", "Authorization"},
		ExposeHeaders:    []string{"Content-Length"},
		AllowCredentials: true,
		MaxAge:           12 * time.Hour,
	}))

	//routes
	api := r.Group("/api")
	{
		api.POST("/auth/google", google_auth.HandleGoogleLogin)
		api.GET("/auth/session", sessionauth.AuthorizateToken)

		api.GET("/groups", middleware.AuthMiddleware(), groups.HandleGetMyGroups)
		api.POST("/groups", middleware.AuthMiddleware(), groups.HandleCreateGroup)
		api.GET("/groups/:id/events", middleware.AuthMiddleware(), event.HandleGetGroupEvents)
		api.GET("/groups/:id/members", middleware.AuthMiddleware(), members.HandleGetMembers)
		api.PUT("/groups/:id", middleware.AuthMiddleware(), groups.HandleEditGroup)
		api.DELETE("/groups/:id/leave", middleware.AuthMiddleware(), groups.HandleLeaveGroup)
		api.GET("/groups/:id/leaderboard", middleware.AuthMiddleware(), groups.HandleGetGroupLeaderboard)
		api.DELETE("/groups/:id/members/:memberID", middleware.AuthMiddleware(), members.KickMember)
		api.POST("/groups/:id/join", middleware.AuthMiddleware(), invite.HandleJoinGroup)
		api.POST("/groups/:id/members/:memberID/promote", middleware.AuthMiddleware(), members.PromoteM)
		api.POST("/groups/:id/members/:memberID/demote", middleware.AuthMiddleware(), members.DemoteM)

		api.GET("/events/:id", middleware.AuthMiddleware(), event.HandleGetEventDetails)
		api.POST("/events/:id/vote", middleware.AuthMiddleware(), event.HandleEventVote)
		api.POST("/events", middleware.AuthMiddleware(), event.HandleCreateEvent)
		api.PUT("/events/:id", middleware.AuthMiddleware(), event.HandleEditEvent)
		api.DELETE("/events/:id", middleware.AuthMiddleware(), event.HandleDeleteEvent)
		api.POST("/events/:id/type-vote", middleware.AuthMiddleware(), event.HandleEventTypeVote)

		api.GET("/places/nearby", middleware.AuthMiddleware(), places.HandleGetNearbyPlaces)
		api.GET("/places/autocomplete", middleware.AuthMiddleware(), places.HandleGetAutocomplete)

	}
	//else Endp
	r.GET("/.well-known/assetlinks.json", invite.HandleAssetLinks)
	r.GET("/join/:id", invite.HandleJoinLandingPage)
	r.GET("/health", health)
	r.GET("/", func(c *gin.Context) {
		c.HTML(http.StatusOK, "index.html", gin.H{
			"Title":       "Shaggy – Organize • Connect • Engage",
			"Description": "Plan events, vote, track attendance and explore meeting spots.",
			"OgTitle":     "Shaggy – Group Activity Manager",
			"Image":       "https://shaggy-app.eu/icons/og-image.png",
			"Url":         "https://shaggy-app.eu",

			"GroupName": "",
		})
	})

	log.Println(" running on http://localhost:8067")
	r.Run(":8067")
}

func health(c *gin.Context) {

	c.JSON(http.StatusOK, gin.H{
		"status":     "ok",
		"go_backend": "running",
	})
}
