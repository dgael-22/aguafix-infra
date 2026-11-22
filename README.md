# AguaFix: infraestructura (Terraform)

Crea en AWS todo lo necesario para publicar la API de AguaFix. No se crea nada a mano en la consola.

| Recurso | Archivo |
|---|---|
| Security group (22, 80, 443; PostgreSQL no se expone) | `main.tf` |
| Key pair (solo la llave pública) | `main.tf` |
| EC2 Ubuntu 24.04 con `user_data` | `main.tf`, `scripts/user_data.sh.tftpl` |
| Bucket S3 de fotos (lectura pública solo en `reports/*`) | `s3.tf` |
| Rol IAM + instance profile para que la API escriba en S3 | `iam.tf` |
| Variables y outputs | `variables.tf`, `outputs.tf` |

El `user_data` de la EC2:

1. Instala Docker y Docker Compose.
2. Escribe `/opt/aguafix/compose.yaml` (API + PostgreSQL + proxy Caddy) y `/opt/aguafix/.env`.
3. Actualiza el hostname de No-IP con la IP pública (`https://dynupdate.no-ip.com/nic/update`). Lo repite en cada arranque y cada 30 minutos (timer de systemd), porque la IP cambia si la instancia se detiene.
4. Descarga la imagen de Docker Hub y levanta los servicios.

La API responde en `http://<hostname>/` y también en `https://<hostname>/`, con un certificado automático de Let's Encrypt, para que el front publicado con HTTPS pueda consumirla.

## Requisitos

- Terraform 1.6 o superior.
- Credenciales de AWS configuradas en tu terminal (`aws configure`, o variables de entorno). Nunca en los archivos `.tf`.
- La imagen `usuario/aguafix-api:latest` ya publicada en Docker Hub (haz un primer push en el repositorio de la API).
- Un hostname creado **una vez** en [noip.com](https://www.noip.com), por ejemplo `aguafix-equipo1.ddns.net`.

## Uso

```bash
# 1. Llave SSH (fuera del repositorio)
ssh-keygen -t ed25519 -f ~/.ssh/aguafix -N ""

# 2. Variables
cp terraform.tfvars.example terraform.tfvars   # PowerShell: copy ...
#    Edita terraform.tfvars con tus valores reales

# 3. Crear la infraestructura
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

Al terminar, Terraform muestra:

| Output | Ejemplo |
|---|---|
| `public_ip` | `3.85.10.20` |
| `api_url` | `http://aguafix-equipo1.ddns.net/` |
| `api_url_https` | `https://aguafix-equipo1.ddns.net/` |
| `ssh_command` | `ssh -i ~/.ssh/aguafix ubuntu@3.85.10.20` |
| `s3_bucket_name` | `aguafix-photos-2026…` |

La instalación tarda de 3 a 5 minutos después del `apply`. Para seguirla:

```bash
ssh -i ~/.ssh/aguafix ubuntu@<public_ip> 'tail -f /var/log/aguafix-setup.log'
```

## Después del primer `apply`

En el repositorio de la API, configura los secretos de GitHub:

- `EC2_HOST`: valor de `public_ip`, o el hostname.
- `EC2_SSH_KEY`: contenido de `~/.ssh/aguafix` (la llave privada).
- `DOCKER_USER` y `DOCKER_PASSWORD`.

Desde ese momento, cada push a `main` despliega solo.

## AWS Academy / Learner Lab

Esas cuentas no permiten crear roles IAM. Pon `existing_instance_profile = "LabInstanceProfile"` en `terraform.tfvars` y Terraform usará ese perfil en lugar de crear uno.

Si la cuenta tiene "Block Public Access" activado a nivel de cuenta, la política pública del bucket fallará. En ese caso revisa la configuración de la cuenta con el profesor.

## Advertencias importantes

- **`sensitive` no cifra nada.** Solo oculta el valor en la terminal. Las contraseñas quedan en texto plano en `terraform.tfstate` y en el `user_data` de la instancia. Por eso el estado **nunca** se sube al repositorio (`.gitignore` lo excluye) y debe quedarse solo en la computadora de quien hace el `apply`.
- **Los datos viven en la EC2.** `docker compose pull/up` conserva la base de datos (volumen `pgdata`). Se pierde con `docker compose down -v`, con `terraform destroy`, o si Terraform **reemplaza** la instancia: cambiar cualquier variable cambia el `user_data` y fuerza el reemplazo. Revisa siempre el `plan`; si dice `must be replaced` en `aws_instance.api`, se borrará la base.
- **`terraform destroy` borra las fotos.** Con `s3_force_destroy = true`, el bucket se elimina aunque tenga objetos.
- **Let's Encrypt** limita a 5 certificados repetidos por semana para el mismo hostname. Si haces muchos `apply`/`destroy` seguidos, el HTTPS puede dejar de funcionar unos días; `http://` sigue funcionando.
- **No-IP gratis** pide confirmar el hostname cada 30 días. Si caduca, la actualización responde `nohost`.
- No uses comillas simples (`'`) dentro de las contraseñas: se escriben entre comillas simples en el `.env` de la EC2.

## Destruir al final

```bash
terraform destroy
```

Esto borra la EC2, la base de datos, el bucket con sus fotos, el security group, el key pair y el rol IAM. El hostname de No-IP se conserva en noip.com.
