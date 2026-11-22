# ---------------------------------------------------------------------------
# Bucket de fotos de los reportes
# ---------------------------------------------------------------------------
resource "aws_s3_bucket" "photos" {
  bucket        = var.s3_bucket_name != "" ? var.s3_bucket_name : null
  bucket_prefix = var.s3_bucket_name != "" ? null : "${var.project_name}-photos-"
  force_destroy = var.s3_force_destroy
}

resource "aws_s3_bucket_ownership_controls" "photos" {
  bucket = aws_s3_bucket.photos.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "photos" {
  bucket = aws_s3_bucket.photos.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Se bloquean las ACL públicas, pero se permite UNA política pública
# de solo lectura para la carpeta reports/ (el front y el correo muestran la foto).
resource "aws_s3_bucket_public_access_block" "photos" {
  bucket = aws_s3_bucket.photos.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = false
  restrict_public_buckets = false
}

data "aws_iam_policy_document" "photos_public_read" {
  statement {
    sid       = "LecturaPublicaFotosReportes"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.photos.arn}/reports/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }
  }
}

resource "aws_s3_bucket_policy" "photos_public_read" {
  bucket = aws_s3_bucket.photos.id
  policy = data.aws_iam_policy_document.photos_public_read.json

  depends_on = [aws_s3_bucket_public_access_block.photos]
}
