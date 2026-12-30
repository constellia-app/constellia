package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"io"
	"log"
	"net/http"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"
)

const (
	maxPhotoSize  = 2 << 20
	maxNameLength = 40
	maxNames      = 20
	maxStars      = 1000
	latestCount   = 50
)

type Observation struct {
	ID             string    `json:"id" bson:"-"`
	Author         string    `json:"author" bson:"author"`
	Date           time.Time `json:"date" bson:"date"`
	Constellations []string  `json:"constellations" bson:"constellations"`
	Stars          int       `json:"stars" bson:"stars"`
}

type Store interface {
	Add(ctx context.Context, observation Observation, photo []byte) (string, error)
	Latest(ctx context.Context, count int) ([]Observation, error)
	Photo(ctx context.Context, id string) ([]byte, error)
}

var errNotFound = errors.New("not found")

func newServer(store Store) http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/health", func(w http.ResponseWriter, r *http.Request) {
		io.WriteString(w, "ok")
	})
	mux.HandleFunc("GET /api/observations", func(w http.ResponseWriter, r *http.Request) {
		observations, err := store.Latest(r.Context(), latestCount)
		if err != nil {
			serverError(w, err)
			return
		}
		if observations == nil {
			observations = []Observation{} // the app expects a list, even an empty one
		}
		writeJSON(w, http.StatusOK, observations)
	})
	mux.HandleFunc("POST /api/observations", func(w http.ResponseWriter, r *http.Request) {
		observation, photo, problem := readObservation(w, r)
		if problem != "" {
			http.Error(w, problem, http.StatusBadRequest)
			return
		}
		id, err := store.Add(r.Context(), observation, photo)
		if err != nil {
			serverError(w, err)
			return
		}
		observation.ID = id
		writeJSON(w, http.StatusCreated, observation)
	})
	mux.HandleFunc("GET /api/observations/{id}/photo", func(w http.ResponseWriter, r *http.Request) {
		photo, err := store.Photo(r.Context(), r.PathValue("id"))
		if errors.Is(err, errNotFound) {
			http.NotFound(w, r)
			return
		}
		if err != nil {
			serverError(w, err)
			return
		}
		w.Header().Set("Content-Type", "image/jpeg")
		w.Header().Set("Cache-Control", "public, max-age=86400")
		w.Write(photo)
	})
	return allowOtherSites(mux)
}

func readObservation(w http.ResponseWriter, r *http.Request) (Observation, []byte, string) {
	r.Body = http.MaxBytesReader(w, r.Body, maxPhotoSize+64<<10)
	if err := r.ParseMultipartForm(maxPhotoSize + 64<<10); err != nil {
		return Observation{}, nil, "the observation must be a form of at most 2 MB"
	}
	author := strings.TrimSpace(r.FormValue("author"))
	if !validName(author) {
		return Observation{}, nil, "the author needs a name of 1 to 40 characters"
	}
	constellations := r.MultipartForm.Value["constellation"]
	if len(constellations) == 0 || len(constellations) > maxNames {
		return Observation{}, nil, "an observation has 1 to 20 constellations"
	}
	for _, name := range constellations {
		if !validName(name) {
			return Observation{}, nil, "a constellation needs a name of 1 to 40 characters"
		}
	}
	stars, err := strconv.Atoi(r.FormValue("stars"))
	if err != nil || stars < 0 || stars > maxStars {
		return Observation{}, nil, "the number of named stars is missing"
	}
	file, _, err := r.FormFile("photo")
	if err != nil {
		return Observation{}, nil, "the photo is missing"
	}
	defer file.Close()
	photo, err := io.ReadAll(io.LimitReader(file, maxPhotoSize+1))
	if err != nil || len(photo) > maxPhotoSize || !bytes.HasPrefix(photo, []byte{0xFF, 0xD8, 0xFF}) {
		return Observation{}, nil, "the photo must be a JPEG of at most 2 MB"
	}
	observation := Observation{
		Author:         author,
		Date:           time.Now().UTC().Truncate(time.Millisecond), // MongoDB keeps milliseconds
		Constellations: constellations,
		Stars:          stars,
	}
	return observation, photo, ""
}

func validName(name string) bool {
	length := utf8.RuneCountInString(name)
	return utf8.ValidString(name) && length >= 1 && length <= maxNameLength && strings.TrimSpace(name) == name
}

func writeJSON(w http.ResponseWriter, status int, value any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(value)
}

func serverError(w http.ResponseWriter, err error) {
	log.Printf("error: %v", err)
	http.Error(w, "the server could not do it, try again later", http.StatusInternalServerError)
}

// allowOtherSites lets the web version of the app call the server from another address.
func allowOtherSites(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		if r.Method == http.MethodOptions {
			w.Header().Set("Access-Control-Allow-Methods", "GET, POST")
			w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}
