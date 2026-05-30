"""
receipt-vault — a deliberately awkward S3 + image-processing customer app.

Exercises the limelite-deploy Python build path AND the S3 storage add-on:
  GET  /health              liveness
  POST /upload              multipart image -> S3 (boto3 put_object), returns key
  GET  /receipts            list object keys in the bucket
  GET  /receipts/{key}      presigned GET URL for an object
  POST /thumbnail           resize an uploaded image with Pillow (native libjpeg/zlib)

Config comes entirely from the environment, the way a real customer app expects
the platform to wire it:
  S3_BUCKET, AWS_REGION, AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY
Binds 0.0.0.0 on $PORT.
"""

import io
import os
import uuid

import boto3
from botocore.config import Config
from botocore.exceptions import BotoCoreError, ClientError
from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.responses import JSONResponse, StreamingResponse
from PIL import Image

app = FastAPI(title="receipt-vault")

S3_BUCKET = os.environ.get("S3_BUCKET", "")
AWS_REGION = os.environ.get("AWS_REGION") or os.environ.get("AWS_DEFAULT_REGION") or "eu-north-1"


def s3():
    """Build an S3 client. boto3 resolves creds from the standard env vars
    (AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY) or the instance role."""
    return boto3.client("s3", region_name=AWS_REGION, config=Config(signature_version="s3v4"))


def _require_bucket():
    if not S3_BUCKET:
        raise HTTPException(
            status_code=503,
            detail="storage not configured: S3_BUCKET is not set in the environment",
        )


@app.get("/health")
def health():
    return {
        "status": "ok",
        "service": "receipt-vault",
        "bucket_configured": bool(S3_BUCKET),
        "region": AWS_REGION,
    }


@app.post("/upload")
async def upload(file: UploadFile = File(...)):
    _require_bucket()
    body = await file.read()
    key = f"receipts/{uuid.uuid4().hex}-{os.path.basename(file.filename or 'upload')}"
    try:
        s3().put_object(
            Bucket=S3_BUCKET,
            Key=key,
            Body=body,
            ContentType=file.content_type or "application/octet-stream",
        )
    except (ClientError, BotoCoreError) as e:
        raise HTTPException(status_code=502, detail=f"s3 put_object failed: {e}")
    return {"ok": True, "key": key, "bytes": len(body)}


@app.get("/receipts")
def list_receipts():
    _require_bucket()
    try:
        resp = s3().list_objects_v2(Bucket=S3_BUCKET, Prefix="receipts/")
    except (ClientError, BotoCoreError) as e:
        raise HTTPException(status_code=502, detail=f"s3 list_objects failed: {e}")
    keys = [o["Key"] for o in resp.get("Contents", [])]
    return {"ok": True, "count": len(keys), "keys": keys}


@app.get("/receipts/{key:path}")
def presign(key: str):
    _require_bucket()
    try:
        url = s3().generate_presigned_url(
            "get_object",
            Params={"Bucket": S3_BUCKET, "Key": key},
            ExpiresIn=900,
        )
    except (ClientError, BotoCoreError) as e:
        raise HTTPException(status_code=502, detail=f"presign failed: {e}")
    return {"ok": True, "key": key, "url": url, "expires_in": 900}


@app.post("/thumbnail")
async def thumbnail(file: UploadFile = File(...)):
    """Resize an uploaded image to a 128px thumbnail with Pillow.
    Exercises native libjpeg/zlib decoders at runtime."""
    body = await file.read()
    try:
        img = Image.open(io.BytesIO(body))
        img.thumbnail((128, 128))
        out = io.BytesIO()
        img.convert("RGB").save(out, format="JPEG", quality=85)
        out.seek(0)
    except Exception as e:  # Pillow raises a variety of decode/format errors
        raise HTTPException(status_code=400, detail=f"image processing failed: {e}")
    return StreamingResponse(out, media_type="image/jpeg")


@app.exception_handler(HTTPException)
async def http_exc_handler(_request, exc: HTTPException):
    return JSONResponse(status_code=exc.status_code, content={"ok": False, "error": exc.detail})


if __name__ == "__main__":
    import uvicorn

    port = int(os.environ.get("PORT", "8000"))
    uvicorn.run(app, host="0.0.0.0", port=port)
