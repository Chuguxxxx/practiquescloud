# Variables de entrada de la práctica

# Región de AWS donde se crearán todos los recursos.
variable "region" {
  description = "Región de AWS donde se despliega la infraestructura."
  type        = string
  default     = "us-east-1"
}

# Nombre del proyecto. Se utiliza para etiquetar los recursos y para el nombre del bucket.
variable "project_name" {
  description = "Nombre del proyecto, usado en etiquetas y nombres de recursos."
  type        = string
  default     = "asix-pt15"
}

# Número de instancias que se crean por cada subred.
variable "instance_count" {
  description = "Número de instancias EC2 que se crean en cada subred."
  type        = number
  default     = 1
}

# Número de subredes de cada tipo (públicas y privadas).
variable "subnet_count" {
  description = "Número de subredes públicas y de subredes privadas."
  type        = number
  default     = 2
}

# Tipo de instancia EC2.
variable "instance_type" {
  description = "Tipo de instancia EC2 que se va a utilizar."
  type        = string
  default     = "t3.micro"
}

# Imagen (AMI) que se usará para crear las instancias.
variable "instance_ami" {
  description = "Identificador de la AMI de Amazon Linux 2023 para la región us-east-1."
  type        = string
  default     = "ami-0f293769d5acd59b0"
}

# Interruptor para crear o no el bucket S3.
variable "create_s3_bucket" {
  description = "Si es true se crea el bucket S3; si es false no se crea."
  type        = bool
  default     = true
}

# Red de la VPC en notación CIDR.
variable "vpc_cidr" {
  description = "Rango de direcciones de la VPC en notación CIDR."
  type        = string
  default     = "10.0.0.0/16"
}

# Red desde la que se permite la conexión SSH.
variable "my_ip" {
  description = "Red en notación CIDR autorizada a conectarse por SSH."
  type        = string
  default     = "0.0.0.0/0"
}
