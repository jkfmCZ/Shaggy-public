// storage/minio.go
package storage

import (
	"context"
	"log"
	"os"
	"strconv"
	"time"

	"github.com/minio/minio-go/v7"
	"github.com/minio/minio-go/v7/pkg/credentials"
)

var MinioClient *minio.Client
var BucketName string
var MinioEndpoint string // Budeme potřebovat pro vytváření URL

func InitMinIO() {
	MinioEndpoint = os.Getenv("MINIO_ENDPOINT")
	accessKey := os.Getenv("MINIO_ACCESS_KEY")
	secretKey := os.Getenv("MINIO_SECRET_KEY")
	BucketName = os.Getenv("MINIO_BUCKET_NAME")
	useSSL, _ := strconv.ParseBool(os.Getenv("MINIO_USE_SSL"))

	//  Inicializujeme
	client, err := minio.New(MinioEndpoint, &minio.Options{
		Creds:  credentials.NewStaticV4(accessKey, secretKey, ""),
		Secure: useSSL,
	})
	if err != nil {
		log.Fatalf("Chyba při inicializaci MinIO klienta: %s", err)
	}

	MinioClient = client

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	exists, err := MinioClient.BucketExists(ctx, BucketName)
	if err != nil {
		log.Fatalf("Chyba při ověřování bucketu: %s", err)
	}

	if !exists {
		// Bucket neexistuje
		err = MinioClient.MakeBucket(ctx, BucketName, minio.MakeBucketOptions{})
		if err != nil {
			log.Fatalf("Chyba při vytváření bucketu: %s", err)
		}
		log.Printf("Vytvořen nový MinIO bucket: %s", BucketName)

		policy := `{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"AWS":["*"]},"Action":["s3:GetObject"],"Resource":["arn:aws:s3:::` + BucketName + `/*"]}]}`
		err = MinioClient.SetBucketPolicy(ctx, BucketName, policy)
		if err != nil {
			log.Fatalf("Chyba při nastavování policy: %s", err)
		}
		log.Printf("Nastavena public policy pro bucket: %s", BucketName)

	} else {
		log.Printf("Úspěšně připojen k MinIO bucketu: %s", BucketName)
	}
}
