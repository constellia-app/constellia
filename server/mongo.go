package main

import (
	"context"
	"errors"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

type mongoStore struct {
	observations *mongo.Collection
}

type observationDocument struct {
	ID          bson.ObjectID `bson:"_id,omitempty"`
	Observation `bson:",inline"`
	Photo       []byte `bson:"photo"`
}

func openMongo(ctx context.Context, uri, database string) (*mongoStore, error) {
	client, err := mongo.Connect(options.Client().ApplyURI(uri))
	if err != nil {
		return nil, err
	}
	if err := client.Ping(ctx, nil); err != nil {
		return nil, err
	}
	observations := client.Database(database).Collection("observations")
	index := mongo.IndexModel{Keys: bson.D{{Key: "date", Value: -1}}}
	if _, err := observations.Indexes().CreateOne(ctx, index); err != nil {
		return nil, err
	}
	return &mongoStore{observations}, nil
}

func (s *mongoStore) Add(ctx context.Context, observation Observation, photo []byte) (string, error) {
	result, err := s.observations.InsertOne(ctx, observationDocument{Observation: observation, Photo: photo})
	if err != nil {
		return "", err
	}
	return result.InsertedID.(bson.ObjectID).Hex(), nil
}

func (s *mongoStore) Latest(ctx context.Context, count int) ([]Observation, error) {
	find := options.Find().
		SetSort(bson.D{{Key: "date", Value: -1}}).
		SetLimit(int64(count)).
		SetProjection(bson.D{{Key: "photo", Value: 0}})
	cursor, err := s.observations.Find(ctx, bson.D{}, find)
	if err != nil {
		return nil, err
	}
	var documents []observationDocument
	if err := cursor.All(ctx, &documents); err != nil {
		return nil, err
	}
	observations := make([]Observation, 0, len(documents))
	for _, document := range documents {
		observation := document.Observation
		observation.ID = document.ID.Hex()
		observations = append(observations, observation)
	}
	return observations, nil
}

func (s *mongoStore) Photo(ctx context.Context, id string) ([]byte, error) {
	objectID, err := bson.ObjectIDFromHex(id)
	if err != nil {
		return nil, errNotFound
	}
	var document observationDocument
	only := options.FindOne().SetProjection(bson.D{{Key: "photo", Value: 1}})
	err = s.observations.FindOne(ctx, bson.D{{Key: "_id", Value: objectID}}, only).Decode(&document)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, errNotFound
	}
	return document.Photo, err
}
