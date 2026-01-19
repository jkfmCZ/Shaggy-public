package places

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"sync"

	"github.com/gin-gonic/gin"
)

type NominatimResult struct {
	PlaceID     int64  `json:"place_id"`
	Lat         string `json:"lat"`
	Lon         string `json:"lon"`
	DisplayName string `json:"display_name"`
	Type        string `json:"type"`
	Address     struct {
		Road        string `json:"road"`
		City        string `json:"city"`
		Town        string `json:"town"`
		Village     string `json:"village"`
		Country     string `json:"country"`
		HouseNumber string `json:"house_number"`
	} `json:"address"`
}

func parseCoord(s string) float64 {
	f, _ := strconv.ParseFloat(s, 64)
	return f
}

func makeViewBox(latStr, lngStr string, offset float64) string {
	lat, err1 := strconv.ParseFloat(latStr, 64)
	lng, err2 := strconv.ParseFloat(lngStr, 64)
	if err1 != nil || err2 != nil {
		return ""
	}
	return fmt.Sprintf("%f,%f,%f,%f", lng-offset, lat+offset, lng+offset, lat-offset)
}

func fetchCategory(query string, viewbox string, resultsChan chan<- []NominatimResult, wg *sync.WaitGroup) {
	defer wg.Done()

	osmURL := fmt.Sprintf(
		"https://nominatim.openstreetmap.org/search?q=%s&format=json&viewbox=%s&bounded=1&limit=5&addressdetails=1",
		url.QueryEscape(query), viewbox,
	)

	req, _ := http.NewRequest("GET", osmURL, nil)
	req.Header.Set("User-Agent", "ShaggyApp/1.0")

	client := &http.Client{}
	resp, err := client.Do(req)
	if err != nil {
		return
	}
	defer resp.Body.Close()

	var items []NominatimResult
	if err := json.NewDecoder(resp.Body).Decode(&items); err == nil {
		resultsChan <- items
	}
}

func HandleGetNearbyPlaces(c *gin.Context) {
	lat := c.Query("lat")
	lng := c.Query("lng")
	viewbox := makeViewBox(lat, lng, 0.02) // Cca 2km čtverec

	if viewbox == "" {
		c.JSON(http.StatusOK, gin.H{"status": "ZERO_RESULTS", "results": []string{}})
		return
	}

	categories := []string{"pub", "restaurant", "cafe", "gym", "park"}

	var wg sync.WaitGroup
	resultsChan := make(chan []NominatimResult, len(categories))

	for _, cat := range categories {
		wg.Add(1)
		go fetchCategory(cat, viewbox, resultsChan, &wg)
	}

	wg.Wait()
	close(resultsChan)

	var finalResults []map[string]interface{}

	for batch := range resultsChan {
		for _, item := range batch {

			latNum := parseCoord(item.Lat)
			lngNum := parseCoord(item.Lon)

			// 1. Hlavní jméno místa
			name := item.DisplayName

			// 2. Adresa pro 'vicinity' (ulice, město)
			// vicinity := ""
			// parts := []string{}

			// // if item.Address.Road != "" {
			// // 	parts = append(parts, item.Address.Road)
			// // } else if item.Address.City != "" {
			// // 	// Pokud nemáme ulici, použijeme město
			// // 	parts = append(parts, item.Address.City)
			// // }
			// if item.Address != "" {
			// 	parts = append(parts, item.Address)
			// }

			if index := strings.Index(name, ","); index != -1 {

				name = strings.TrimSpace(name[:index])

			}

			vicinity := item.DisplayName

			types := item.Type

			if types == "park" {
				name = "Park " + name
			}

			place := map[string]interface{}{
				"name":     name,
				"vicinity": vicinity,
				"rating":   4.5,
				"types":    types,
				"geometry": map[string]interface{}{
					"location": map[string]interface{}{
						"lat": latNum,
						"lng": lngNum,
					},
				},
			}
			finalResults = append(finalResults, place)
		}
	}

	c.JSON(http.StatusOK, gin.H{"status": "OK", "results": finalResults})
}

func HandleGetAutocomplete(c *gin.Context) {
	input := c.Query("input")
	encodedInput := url.QueryEscape(input)
	lat := c.Query("lat")
	lng := c.Query("lng")

	viewbox := makeViewBox(lat, lng, 0.5)
	viewboxParam := ""
	if viewbox != "" {
		viewboxParam = fmt.Sprintf("&viewbox=%s&bounded=0", viewbox)
	}

	osmURL := fmt.Sprintf(
		"https://nominatim.openstreetmap.org/search?q=%s&format=json&addressdetails=1&limit=5%s",
		encodedInput, viewboxParam,
	)

	req, _ := http.NewRequest("GET", osmURL, nil)
	req.Header.Set("User-Agent", "ShaggyApp/1.0")

	client := &http.Client{}
	resp, err := client.Do(req)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "OSM Error"})
		return
	}
	defer resp.Body.Close()

	var osmResults []NominatimResult
	_ = json.NewDecoder(resp.Body).Decode(&osmResults)

	var googlePredictions []map[string]interface{}

	for _, item := range osmResults {
		mainText := item.DisplayName
		secondaryText := item.Address.City
		if secondaryText == "" {
			secondaryText = item.Address.Town
		}
		if secondaryText == "" {
			secondaryText = item.Address.Country
		}

		latNum := parseCoord(item.Lat)
		lngNum := parseCoord(item.Lon)

		prediction := map[string]interface{}{
			"description": item.DisplayName,
			"place_id":    "osm_id",
			"structured_formatting": map[string]string{
				"main_text":      mainText,
				"secondary_text": secondaryText,
			},
			"lat": latNum,
			"lng": lngNum,
		}
		googlePredictions = append(googlePredictions, prediction)
	}

	c.JSON(http.StatusOK, gin.H{"status": "OK", "predictions": googlePredictions})
}
