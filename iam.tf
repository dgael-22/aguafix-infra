# ---------------------------------------------------------------------------
# Rol de la EC2: la API sube fotos a S3 sin llaves de acceso en el código.
# Si var.existing_instance_profile tiene valor (AWS Academy), no se crea nada aquí.
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "photos_access" {
  statement {
    sid       = "FotosDeReportes"
    actions   = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.photos.arn}/reports/*"]
  }
}

resource "aws_iam_role" "api" {
  count              = var.existing_instance_profile == "" ? 1 : 0
  name               = "${var.project_name}-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

resource "aws_iam_role_policy" "photos_access" {
  count  = var.existing_instance_profile == "" ? 1 : 0
  name   = "${var.project_name}-s3-photos"
  role   = aws_iam_role.api[0].id
  policy = data.aws_iam_policy_document.photos_access.json
}

resource "aws_iam_instance_profile" "api" {
  count = var.existing_instance_profile == "" ? 1 : 0
  name  = "${var.project_name}-ec2-profile"
  role  = aws_iam_role.api[0].name
}
