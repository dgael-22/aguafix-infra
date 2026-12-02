# ---------------------------------------------------------------------------
# Generales
# ---------------------------------------------------------------------------
variable "aws_region" {
  description = "Región de AWS donde se crea todo"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefijo para nombrar los recursos"
  type        = string
  default     = "aguafix"
}

# ---------------------------------------------------------------------------
# EC2 y SSH
# ---------------------------------------------------------------------------
variable "instance_type" {
  description = "Tipo de instancia EC2 (x86_64)"
  type        = string
  default     = "t3.small"
}

variable "root_volume_size" {
  description = "Tamaño del disco raíz en GB (ahí vive el volumen de PostgreSQL)"
  type        = number
  default     = 20
}

variable "ssh_public_key_path" {
  description = "Ruta a la llave PÚBLICA SSH (.pub) generada con ssh-keygen. La llave nunca va en el repositorio."
  type        = string
  default     = "~/.ssh/aguafix.pub"
}

variable "ssh_allowed_cidr" {
  description = "Rango que puede entrar por SSH. GitHub Actions usa IPs variables, por eso el valor por defecto es abierto."
  type        = string
  default     = "0.0.0.0/0"
}

variable "existing_instance_profile" {
  description = "Nombre de un instance profile existente (por ejemplo LabInstanceProfile en AWS Academy). Vacío = Terraform crea el rol y el profile."
  type        = string
  default     = ""
}

# ---------------------------------------------------------------------------
# Imagen de la API
# ---------------------------------------------------------------------------
variable "docker_image" {
  description = "Imagen pública de Docker Hub, por ejemplo usuario/aguafix-api:latest"
  type        = string
}

variable "cors_origin" {
  description = "Orígenes del front permitidos por CORS, separados por coma"
  type        = string
  default     = "*"
}

# ---------------------------------------------------------------------------
# Base de datos
# ---------------------------------------------------------------------------
variable "db_name" {
  description = "Nombre de la base de datos"
  type        = string
  default     = "aguafix"
}

variable "db_user" {
  description = "Usuario de PostgreSQL"
  type        = string
  default     = "aguafix"
}

variable "db_password" {
  description = "Contraseña de PostgreSQL (sin comillas simples)"
  type        = string
  sensitive   = true
}

# ---------------------------------------------------------------------------
# Sesión
# ---------------------------------------------------------------------------
variable "jwt_secret" {
  description = "Secreto para firmar los JWT (mínimo 32 caracteres)"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.jwt_secret) >= 32
    error_message = "jwt_secret debe tener al menos 32 caracteres."
  }
}

# ---------------------------------------------------------------------------
# S3
# ---------------------------------------------------------------------------
variable "s3_bucket_name" {
  description = "Nombre fijo del bucket. Vacío = Terraform genera uno único con prefijo."
  type        = string
  default     = ""
}

variable "s3_force_destroy" {
  description = "true permite que terraform destroy borre el bucket aunque tenga fotos (SE PIERDEN LAS FOTOS)"
  type        = bool
  default     = true
}

# ---------------------------------------------------------------------------
# Correo
# ---------------------------------------------------------------------------
variable "mail_host" {
  description = "Servidor SMTP"
  type        = string
  default     = "smtp.gmail.com"
}

variable "mail_port" {
  description = "Puerto SMTP (465 = SSL)"
  type        = number
  default     = 465
}

variable "mail_user" {
  description = "Usuario SMTP"
  type        = string
  sensitive   = true
}

variable "mail_password" {
  description = "Contraseña SMTP (con Gmail, contraseña de aplicación)"
  type        = string
  sensitive   = true
}

variable "mail_from" {
  description = "Remitente visible. Vacío = AguaFix <mail_user>"
  type        = string
  default     = ""
}

variable "maintenance_email" {
  description = "Correo de la cuadrilla que recibe cada reporte"
  type        = string
  sensitive   = true
}

# ---------------------------------------------------------------------------
# No-IP
# ---------------------------------------------------------------------------
variable "noip_username" {
  description = "Usuario (o correo) de la cuenta No-IP"
  type        = string
  sensitive   = true
}

variable "noip_password" {
  description = "Contraseña de la cuenta No-IP"
  type        = string
  sensitive   = true
}

variable "noip_hostname" {
  description = "Hostname creado en noip.com, por ejemplo aguafix-equipo1.ddns.net"
  type        = string
  sensitive   = true
}
