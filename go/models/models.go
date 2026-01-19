package models

import (
	"time"

	"gorm.io/gorm"
)

type VoteStatus string

const (
	VoteStatusYes   VoteStatus = "Yes"
	VoteStatusMaybe VoteStatus = "Maybe"
	VoteStatusNo    VoteStatus = "No"
	VoteStatusNone  VoteStatus = "None"
)

type Role string

const (
	RoleAdmin  Role = "admin"
	RoleMember Role = "member"
)

type User struct {
	gorm.Model

	GoogleID       string    `gorm:"column:google_id;uniqueIndex" json:"google_id"`
	Email          string    `gorm:"column:email;uniqueIndex" json:"email"`
	Name           string    `gorm:"column:name" json:"name"`
	FirstName      string    `gorm:"column:first_name" json:"firstName"`
	LastName       string    `gorm:"column:last_name" json:"lastName"`
	PictureURL     string    `gorm:"column:picture_url" json:"pictureURL"`
	Session_Token  string    `json:"session_token"`
	TokenExpiresAt time.Time `json:"token_expires_at"`
}

type GoogleUserInfo struct {
	GoogleID  string `json:"id"`
	Email     string `json:"email"`
	Name      string `json:"name"`
	FirstName string `json:"given_name"`
	LastName  string `json:"family_name"`
	Picture   string `json:"picture"`
}

type Group struct {
	gorm.Model
	Name        string `gorm:"not null" json:"Name"`
	Description string `json:"Description"`
	ImageURL    string `json:"ImageURL"`

	CreatedByUserID uint `gorm:"not null" json:"CreatedByUserID"`
	CreatedByUser   User `gorm:"foreignKey:CreatedByUserID;constraint:OnUpdate:CASCADE,OnDelete:RESTRICT" json:"-"`
}

type GroupMember struct {
	UserID     uint      `gorm:"primaryKey;autoIncrement:false"`
	GroupID    uint      `gorm:"primaryKey;autoIncrement:false"`
	Role       Role      `gorm:"default:'member'"`
	JoinedAt   time.Time `gorm:"autoCreateTime"`
	User       User      `gorm:"foreignKey:UserID;references:ID"`
	Points     int       `json:"points" gorm:"default:0"`
	PictureURL string    `json:"picture_url"`
}

type Event struct {
	gorm.Model
	Title                  string    `json:"Title"`
	Description            string    `json:"Description"`
	Date                   time.Time `json:"Date"`
	Location               string    `json:"Location"`
	ImageURL               string    `json:"ImageURL"`
	GroupID                uint      `gorm:"not null" json:"GroupID"`
	Group                  Group     `gorm:"foreignKey:GroupID" json:"-"`
	EnableAttendanceVoting bool      `gorm:"default:true" json:"EnableAttendanceVoting"`
	EnableEventTypeVoting  bool      `gorm:"default:false" json:"EnableEventTypeVoting"`
}

type EventAttendee struct {
	UserID     uint       `gorm:"primaryKey" json:"UserID"`
	EventID    uint       `gorm:"primaryKey" json:"EventID"`
	Status     VoteStatus `gorm:"type:varchar(10);default:'None';not null" json:"Status"`
	VotedAt    time.Time  `gorm:"autoUpdateTime" json:"VotedAt"`
	User       User       `gorm:"foreignKey:UserID;constraint:OnUpdate:CASCADE,OnDelete:CASCADE" json:"-"`
	Event      Event      `gorm:"foreignKey:EventID;constraint:OnUpdate:CASCADE,OnDelete:CASCADE" json:"-"`
	PictureURL string     `gorm:"column:picture_url" json:"picture_url"`
}

type EventVoteOption struct {
	gorm.Model
	EventID     uint   `gorm:"not null" json:"EventID"`
	Title       string `gorm:"not null" json:"Title"`
	Description string `json:"Description"`
	PictureURL  string `json:"PictureURL"`
	Event       Event  `gorm:"foreignKey:EventID;constraint:OnUpdate:CASCADE,OnDelete:CASCADE" json:"-"`
}

type EventTypeVote struct {
	UserID   uint            `gorm:"primaryKey" json:"UserID"`
	EventID  uint            `gorm:"primaryKey" json:"EventID"`
	OptionID uint            `gorm:"not null" json:"OptionID"`
	VotedAt  time.Time       `gorm:"autoUpdateTime" json:"VotedAt"`
	User     User            `gorm:"foreignKey:UserID;constraint:OnUpdate:CASCADE,OnDelete:CASCADE" json:"-"`
	Event    Event           `gorm:"foreignKey:EventID;constraint:OnUpdate:CASCADE,OnDelete:CASCADE" json:"-"`
	Option   EventVoteOption `gorm:"foreignKey:OptionID;constraint:OnUpdate:CASCADE,OnDelete:CASCADE" json:"-"`
}
