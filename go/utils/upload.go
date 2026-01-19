package utils

import (
	"context"
	"fmt"
	"net/http"
	"path/filepath"
	"shaggy-backend/storage"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"github.com/minio/minio-go/v7"
)

func UploadImageToMinIO(c *gin.Context, fileKey string, destinationFolder string) (string, error) {
	fileHeader, err := c.FormFile(fileKey)
	if err != nil {

		if err == http.ErrMissingFile {
			return "", nil
		}

		return "", fmt.Errorf("error while reading file: %w", err)
	}

	file, err := fileHeader.Open()
	if err != nil {
		return "", fmt.Errorf("cerror while reading file: %w", err)
	}
	defer file.Close()

	//name
	ext := filepath.Ext(fileHeader.Filename)
	objectName := fmt.Sprintf("%s/%s%s", destinationFolder, uuid.New().String(), ext)

	// minio upload
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()

	_, err = storage.MinioClient.PutObject(ctx, storage.BucketName, objectName, file, fileHeader.Size, minio.PutObjectOptions{
		ContentType: fileHeader.Header.Get("Content-Type"),
	})

	if err != nil {
		return "", fmt.Errorf("upload on Minio has failed: %w", err)
	}

	imageURL := fmt.Sprintf("http://%s/%s/%s", storage.MinioEndpoint, storage.BucketName, objectName)

	return imageURL, nil
}
