package main

import (
	"context"
	"log"
	"net/http"
	"os"
	"time"
)

func main() {
	uri := setting("MONGODB_URI", "mongodb://localhost:27017")
	port := setting("PORT", "8080")

	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	store, err := openMongo(ctx, uri, setting("MONGODB_DATABASE", "constellia"))
	if err != nil {
		log.Fatalf("cannot reach MongoDB: %v", err)
	}

	log.Printf("Constellia server on port %s", port)
	log.Fatal(http.ListenAndServe(":"+port, newServer(store)))
}

func setting(name, fallback string) string {
	if value := os.Getenv(name); value != "" {
		return value
	}
	return fallback
}
