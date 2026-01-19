@echo off
set /p MINIO_PASSWORD="Zadej heslo pro MinIO (minioadmin): "

echo.
echo Nastavuji alias pro MinIO...
docker exec shaggydb_minio_1 mc alias set myminio http://localhost:9000 minioadmin %MINIO_PASSWORD%

echo.
echo Vytvarim bucket shaggy-images (pokud neexistuje)...
docker exec shaggydb_minio_1 mc mb myminio/shaggy-images --ignore-existing

echo.
echo Nastavuji bucket jako verejny (public download)...
docker exec shaggydb_minio_1 mc anonymous set download myminio/shaggy-images

echo.
echo HOTOVO!
pause