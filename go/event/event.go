// event.go
package event

import (
	"encoding/json"
	"log"
	"net/http"
	"shaggy-backend/db"
	"shaggy-backend/models"
	"shaggy-backend/utils"
	"time"

	"strconv"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"
)

// --- Struktury pro odpověď (Response) ---
type AttendeeInfo struct {
	ID     uint   `json:"id"`
	Name   string `json:"name"`
	Avatar string `json:"avatar"`
	Role   string `json:"role"`
}

type EventCardResponse struct {
	Event          models.Event      `json:"event"`
	AttendeeCount  int64             `json:"attendeeCount"`
	UserVoteStatus models.VoteStatus `json:"userVoteStatus"`
}

type EventTypeOptionResponse struct {
	Option    models.EventVoteOption `json:"option"`
	VoteCount int64                  `json:"voteCount"`
	HasVoted  bool                   `json:"hasVoted"`
}

type EventDetailResponse struct {
	Event              models.Event                         `json:"event"`
	ParticipantsByVote map[models.VoteStatus][]AttendeeInfo `json:"participantsByVote"`
	CurrentUserVote    models.VoteStatus                    `json:"currentUserVote"`
	EventTypeOptions   []EventTypeOptionResponse            `json:"eventTypeOptions"`
}
type LeaderboardEntry struct {
	User  models.User `json:"user"`  // Posíláme CELÝ objekt uživatele
	Score int         `json:"score"` // Posíláme body z DB
	Role  string      `json:"role"`
}

// --- Handlery ---

// GET /api/groups/:id/events
func HandleGetGroupEvents(c *gin.Context) {
	groupIDStr := c.Param("id")
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	var events []models.Event
	if err := gormDB.Where("group_id = ?", groupIDStr).Order("date desc").Find(&events).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Events not found for this group"})
		return
	}

	var responseData []EventCardResponse

	for _, event := range events {
		var attendeeCount int64
		gormDB.Model(&models.EventAttendee{}).
			Where("event_id = ? AND status = ?", event.ID, models.VoteStatusYes).
			Count(&attendeeCount)

		var attendee models.EventAttendee
		userVoteStatus := models.VoteStatusNone
		err := gormDB.Where("event_id = ? AND user_id = ?", event.ID, loggedInUser.ID).First(&attendee).Error
		if err == nil {
			userVoteStatus = attendee.Status
		}

		responseData = append(responseData, EventCardResponse{
			Event:          event,
			AttendeeCount:  attendeeCount,
			UserVoteStatus: userVoteStatus,
		})
	}
	c.JSON(http.StatusOK, responseData)
}

// GET /api/events/:id
func HandleGetEventDetails(c *gin.Context) {
	eventID := c.Param("id")
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	var event models.Event
	if err := gormDB.First(&event, eventID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Event not found"})
		return
	}

	// 1. Vždy inicializujeme VŠECHNA pole v odpovědi
	response := EventDetailResponse{
		Event:              event,
		ParticipantsByVote: make(map[models.VoteStatus][]AttendeeInfo), // Prázdná mapa
		CurrentUserVote:    models.VoteStatusNone,
		EventTypeOptions:   make([]EventTypeOptionResponse, 0), // Prázdný seznam
	}

	// Inicializujeme mapu pro 'ParticipantsByVote', aby nikdy nebyla 'null'
	response.ParticipantsByVote[models.VoteStatusYes] = []AttendeeInfo{}
	response.ParticipantsByVote[models.VoteStatusMaybe] = []AttendeeInfo{}
	response.ParticipantsByVote[models.VoteStatusNo] = []AttendeeInfo{}
	response.ParticipantsByVote[models.VoteStatusNone] = []AttendeeInfo{}

	// 2. Podíváme se na typ hlasování
	if event.EnableEventTypeVoting {
		// --- Logika pro Hlasování o Typu ---
		var options []models.EventVoteOption
		gormDB.Where("event_id = ?", event.ID).Find(&options)

		var responseOptions []EventTypeOptionResponse
		for _, option := range options {
			var count int64
			gormDB.Model(&models.EventTypeVote{}).Where("option_id = ?", option.ID).Count(&count)

			var userVote models.EventTypeVote
			hasVoted := false
			err := gormDB.Where("user_id = ? AND event_id = ? AND option_id = ?", loggedInUser.ID, event.ID, option.ID).First(&userVote).Error
			if err == nil {
				hasVoted = true
			}

			responseOptions = append(responseOptions, EventTypeOptionResponse{
				Option:    option,
				VoteCount: count,
				HasVoted:  hasVoted,
			})
		}
		response.EventTypeOptions = responseOptions

	} else if event.EnableAttendanceVoting {
		// --- Logika pro Hlasování o Účasti ---
		var attendees []models.EventAttendee
		gormDB.Where("event_id = ?", eventID).Find(&attendees)

		for _, att := range attendees {
			var user models.User
			gormDB.First(&user, att.UserID)
			attendeeInfo := AttendeeInfo{
				ID: user.ID, Name: user.FirstName + " " + user.LastName, Avatar: user.PictureURL, Role: "Group Member",
			}
			response.ParticipantsByVote[att.Status] = append(response.ParticipantsByVote[att.Status], attendeeInfo)
			if att.UserID == loggedInUser.ID {
				response.CurrentUserVote = att.Status
			}
		}
	}

	c.JSON(http.StatusOK, response)

}

// POST /api/events/:id/vote

// 🔽 NAHRAĎ CELOU TUTO FUNKCI 🔽
// POST /api/events/:id/vote
func HandleEventVote(c *gin.Context) {
	eventIDStr := c.Param("id")
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	eventIDInt, err := strconv.Atoi(eventIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid event ID format"})
		return
	}

	var input struct {
		Vote string `json:"vote"`
	}
	if err := c.BindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid input"})
		return
	}

	newVoteStatus := models.VoteStatus(input.Vote)

	// 1. Najdeme event (abychom znali GroupID)
	var event models.Event
	if err := gormDB.First(&event, uint(eventIDInt)).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Event not found"})
		return
	}

	// 2. Najdeme starý hlas
	var oldVote models.EventAttendee
	oldVoteStatus := models.VoteStatusNone
	err = gormDB.Where("event_id = ? AND user_id = ?", eventIDInt, loggedInUser.ID).First(&oldVote).Error
	if err == nil {
		oldVoteStatus = oldVote.Status
	}

	// Pokud je hlas stejný jako předtím, nic neděláme
	if oldVoteStatus == newVoteStatus {
		c.JSON(http.StatusOK, gin.H{"status": "ok", "newVote": newVoteStatus, "info": "Vote unchanged"})
		return
	}

	// 3. Hlas uložíme VŽDYCKY (mimo transakci)
	attendeeVote := models.EventAttendee{
		UserID:  loggedInUser.ID,
		EventID: uint(eventIDInt),
	}
	if err := gormDB.Where(attendeeVote).Assign(models.EventAttendee{Status: newVoteStatus}).FirstOrCreate(&attendeeVote).Error; err != nil {
		// Pokud selže i tohle, je to velký problém
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to save vote", "details": err.Error()})
		return
	}

	// 4. Teď se POKUSÍME aktualizovat body (pokud se hlas změnil)

	// 4a. Vypočítáme změnu bodů (delta)
	pointDelta := 0
	if newVoteStatus == models.VoteStatusYes {
		pointDelta += 1
	} else if newVoteStatus == models.VoteStatusNo {
		pointDelta -= 1
	}

	// Zrušení efektu starého hlasu
	if oldVoteStatus == models.VoteStatusYes {
		pointDelta -= 1 // Přišel o bod za "Yes"
	} else if oldVoteStatus == models.VoteStatusNo {
		pointDelta += 1 // Vrátil se mu bod za "No"
	}

	if pointDelta != 0 {
		// 4b. Najdeme člena skupiny a atomicky updatujeme body
		// Použijeme Model() a Where() pro přímý update, je to bezpečnější
		err := gormDB.Model(&models.GroupMember{}).
			Where("user_id = ? AND group_id = ?", loggedInUser.ID, event.GroupID).
			Update("points", gorm.Expr("points + ?", pointDelta)).Error

		if err != nil {
			// Selhání bodů ZALOGUJEME, ale neposíláme chybu 500
			// Hlas je uložený, to je hlavní.
			log.Printf("WARN: Failed to update points for user %d in group %d. Error: %v", loggedInUser.ID, event.GroupID, err)
		}
	}

	c.JSON(http.StatusOK, gin.H{"status": "ok", "newVote": newVoteStatus})
}

// POST /api/events

// POST /api/events/:id/type-vote
func HandleEventTypeVote(c *gin.Context) {
	eventIDStr := c.Param("id")
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	eventIDInt, err := strconv.Atoi(eventIDStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid event ID format"})
		return
	}
	eventID := uint(eventIDInt)

	var input struct {
		OptionID uint `json:"option_id"`
	}
	if err := c.BindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid input, 'option_id' required"})
		return
	}

	var option models.EventVoteOption
	if err := gormDB.Where("id = ? AND event_id = ?", input.OptionID, eventID).First(&option).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Vote option not found for this event"})
		return
	}

	vote := models.EventTypeVote{
		UserID:  loggedInUser.ID,
		EventID: eventID,
	}

	if err := gormDB.Where(vote).Assign(models.EventTypeVote{OptionID: input.OptionID}).FirstOrCreate(&vote).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to save vote", "details": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "vote recorded"})
}

// DELETE /api/events/:id
func HandleDeleteEvent(c *gin.Context) {
	eventID := c.Param("id")
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	// 1. Najdeme událost, kterou chceme smazat
	var event models.Event
	if err := gormDB.First(&event, eventID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Event not found"})
		return
	}

	// --- Kontrola Admina ---
	// Zkontrolujeme, zda přihlášený uživatel je adminem skupiny, kam událost patří
	var membership models.GroupMember
	err := gormDB.Where("user_id = ? AND group_id = ? AND role = ?",
		loggedInUser.ID,  // ID přihlášeného uživatele
		event.GroupID,    // ID skupiny, ve které je událost
		models.RoleAdmin, // A jeho role musí být admin
	).First(&membership).Error

	// Zkontrolujeme výsledek dotazu
	if err != nil {
		if err == gorm.ErrRecordNotFound {
			// Záznam nenašel = není admin
			c.JSON(http.StatusForbidden, gin.H{"error": "Permission denied: You are not an admin of this group"})
			return
		}
		// Jiná databázová chyba
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database error checking permissions", "details": err.Error()})
		return
	}
	// --- Konec kontroly ---

	// 3. Smažeme událost
	if err := gormDB.Delete(&event).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to delete event", "details": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "event deleted"})
}

// PUT /api/events/:id
func HandleCreateEvent(c *gin.Context) {
	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	// 1. Zpracujeme obrázek
	// Klíč "event_image" musí odpovídat Flutteru
	imageURL, err := utils.UploadImageToMinIO(c, "event_image", "event-images")
	if err != nil {
		log.Printf("Chyba při uploadu obrázku eventu: %v", err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Chyba při nahrávání obrázku"})
		return
	}

	// 2. Získáme textová data z formuláře
	title := c.PostForm("title")
	description := c.PostForm("description")
	location := c.PostForm("location")
	dateStr := c.PostForm("date") // ISO 8601 string
	groupIDStr := c.PostForm("group_id")
	enableAttendanceVotingStr := c.PostForm("enable_attendance_voting")
	enableEventTypeVotingStr := c.PostForm("enable_event_type_voting")

	// 🔽 TADY JE TO KOUZLO (Go) 🔽
	eventTypeOptionsJSON := c.PostForm("event_type_options") // JSON jako string

	// --- 3. Parsování a validace ---
	groupID, _ := strconv.ParseUint(groupIDStr, 10, 32)
	eventDate, _ := time.Parse(time.RFC3339, dateStr)
	enableAttendanceVoting, _ := strconv.ParseBool(enableAttendanceVotingStr)
	enableEventTypeVoting, _ := strconv.ParseBool(enableEventTypeVotingStr)

	// Definujeme strukturu, do které budeme parsovat
	type EventTypeOptionInput struct {
		Title       string `json:"title"`
		Description string `json:"description"`
		PictureURL  string `json:"picture_url"`
	}
	var eventTypeOptions []EventTypeOptionInput

	// Rozparsujeme JSON string
	if eventTypeOptionsJSON != "" {
		if err := json.Unmarshal([]byte(eventTypeOptionsJSON), &eventTypeOptions); err != nil {
			log.Printf("Chyba parsování eventTypeOptions: %v", err)
			c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid format for event_type_options"})
			return
		}
	}

	// Kontrola admina
	if err := gormDB.Where("user_id = ? AND group_id = ? AND role = ?", loggedInUser.ID, groupID, models.RoleAdmin).First(&models.GroupMember{}).Error; err != nil {
		c.JSON(http.StatusForbidden, gin.H{"error": "Permission denied"})
		return
	}

	// 4. Sestavení nového eventu
	newEvent := models.Event{
		Title:                  title,
		Description:            description,
		Date:                   eventDate,
		Location:               location,
		ImageURL:               imageURL, // 👈 ULOŽÍME URL OBRÁZKU
		GroupID:                uint(groupID),
		EnableAttendanceVoting: enableAttendanceVoting,
		EnableEventTypeVoting:  enableEventTypeVoting,
	}

	// 5. Transakce
	err = gormDB.Transaction(func(tx *gorm.DB) error {
		if err := tx.Create(&newEvent).Error; err != nil {
			return err
		}

		// Použijeme náš rozparsovaný seznam
		if newEvent.EnableEventTypeVoting && len(eventTypeOptions) > 0 {
			for _, opt := range eventTypeOptions {
				newOption := models.EventVoteOption{
					EventID:     newEvent.ID,
					Title:       opt.Title,
					Description: opt.Description,
					PictureURL:  opt.PictureURL,
				}
				if err := tx.Create(&newOption).Error; err != nil {
					return err
				}
			}
		}
		return nil
	})

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create event or options", "details": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, newEvent)
}

func HandleEditEvent(c *gin.Context) {
	eventIDStr := c.Param("id")
	eventID, err := strconv.ParseUint(eventIDStr, 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid event ID"})
		return
	}

	userCtx, _ := c.Get("user")
	loggedInUser := userCtx.(models.User)
	gormDB := db.ConnectDB()

	var existingEvent models.Event
	if err := gormDB.First(&existingEvent, eventID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Event not found"})
		return
	}

	if err := gormDB.Where("user_id = ? AND group_id = ? AND role = ?", loggedInUser.ID, existingEvent.GroupID, models.RoleAdmin).First(&models.GroupMember{}).Error; err != nil {
		c.JSON(http.StatusForbidden, gin.H{"error": "Permission denied"})
		return
	}

	imageURL, err := utils.UploadImageToMinIO(c, "event_image", "event-images")
	if err != nil {
		log.Printf("Chyba při uploadu obrázku eventu: %v", err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Chyba při nahrávání obrázku"})
		return
	}

	title := c.PostForm("title")
	description := c.PostForm("description")
	location := c.PostForm("location")
	dateStr := c.PostForm("date")
	enableAttendanceVotingStr := c.PostForm("enable_attendance_voting")
	enableEventTypeVotingStr := c.PostForm("enable_event_type_voting")
	eventTypeOptionsJSON := c.PostForm("event_type_options")

	eventDate, _ := time.Parse(time.RFC3339, dateStr)
	enableAttendanceVoting, _ := strconv.ParseBool(enableAttendanceVotingStr)
	enableEventTypeVoting, _ := strconv.ParseBool(enableEventTypeVotingStr)

	type EventTypeOptionInput struct {
		Title       string `json:"title"`
		Description string `json:"description"`
		PictureURL  string `json:"picture_url"`
	}
	var eventTypeOptions []EventTypeOptionInput
	if eventTypeOptionsJSON != "" {
		if err := json.Unmarshal([]byte(eventTypeOptionsJSON), &eventTypeOptions); err != nil {
			log.Printf("Chyba parsování eventTypeOptions: %v", err)
			c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid format for event_type_options"})
			return
		}
	}

	err = gormDB.Transaction(func(tx *gorm.DB) error {

		existingEvent.Title = title
		existingEvent.Description = description
		existingEvent.Date = eventDate
		existingEvent.Location = location
		existingEvent.EnableAttendanceVoting = enableAttendanceVoting
		existingEvent.EnableEventTypeVoting = enableEventTypeVoting

		if imageURL != "" {

			existingEvent.ImageURL = imageURL
		}

		if err := tx.Save(&existingEvent).Error; err != nil {
			return err
		}

		if err := tx.Where("event_id = ?", eventID).Delete(&models.EventVoteOption{}).Error; err != nil {
			return err
		}

		// tx.Where("event_id = ?", eventID).Delete(&models.EventTypeVote{})

		if existingEvent.EnableEventTypeVoting && len(eventTypeOptions) > 0 {
			for _, opt := range eventTypeOptions {
				newOption := models.EventVoteOption{
					EventID:     existingEvent.ID,
					Title:       opt.Title,
					Description: opt.Description,
					PictureURL:  opt.PictureURL,
				}
				if err := tx.Create(&newOption).Error; err != nil {
					return err
				}
			}
		}

		return nil
	})

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update event or options", "details": err.Error()})
		return
	}

	c.JSON(http.StatusOK, existingEvent)
}
