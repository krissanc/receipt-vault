# receipt-vault

A small FastAPI service that stores uploaded receipt images in S3 and makes
thumbnails. Built to smoke-test the limelite-deploy Python + S3 path.

## Endpoints
- `GET /health`
- `POST /upload` — multipart `file` → stored in S3, returns the object key
- `GET /receipts` — list stored object keys
- `GET /receipts/{key}` — presigned download URL
- `POST /thumbnail` — multipart `file` → 128px JPEG thumbnail (Pillow)

## Configuration (environment)
- `S3_BUCKET`, `AWS_REGION`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`
- `PORT` — bind port (the platform sets this)

Run locally: `python main.py`
