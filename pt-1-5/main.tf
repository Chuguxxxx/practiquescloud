# Recursos principales de la práctica

# Zonas de disponibilidad que ofrece la región configurada. Se usan para repartir
# las subredes entre zonas distintas.
data "aws_availability_zones" "available" {
  state = "available"
}

# Identificador de la cuenta de AWS. Se utiliza para que el nombre del bucket S3
# sea único, ya que los nombres de bucket son globales.
data "aws_caller_identity" "current" {}

# VPC donde se crea toda la infraestructura. El rango de direcciones se toma
# de la variable vpc_cidr.
resource "aws_vpc" "vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name    = "${var.project_name}-vpc"
    Project = var.project_name
  }
}

# Subredes públicas. Se crean var.subnet_count subredes y cada una recibe un
# CIDR calculado con cidrsubnet() a partir del CIDR de la VPC. Cada subred se
# coloca en una zona de disponibilidad diferente.
resource "aws_subnet" "public" {
  count                   = var.subnet_count
  vpc_id                  = aws_vpc.vpc.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone       = element(data.aws_availability_zones.available.names, count.index)
  map_public_ip_on_launch = true

  tags = {
    Name    = "${var.project_name}-public-subnet-${count.index + 1}"
    Project = var.project_name
  }
}

# Subredes privadas. Se calculan con cidrsubnet() empezando después de las
# subredes públicas para que los rangos no se solapen. No asignan IP pública
# al lanzar instancias.
resource "aws_subnet" "private" {
  count                   = var.subnet_count
  vpc_id                  = aws_vpc.vpc.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index + var.subnet_count)
  availability_zone       = element(data.aws_availability_zones.available.names, count.index)
  map_public_ip_on_launch = false

  tags = {
    Name    = "${var.project_name}-private-subnet-${count.index + 1}"
    Project = var.project_name
  }
}

# Internet Gateway de la VPC. Es la puerta de salida y entrada a Internet.
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.vpc.id

  tags = {
    Name    = "${var.project_name}-igw"
    Project = var.project_name
  }
}

# Tabla de rutas pública. Contiene la ruta por defecto (0.0.0.0/0) hacia el
# Internet Gateway, de modo que las subredes públicas tienen salida a Internet.
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name    = "${var.project_name}-public-route-table"
    Project = var.project_name
  }
}

# Asociación de la tabla de rutas pública con cada una de las subredes públicas.
resource "aws_route_table_association" "public" {
  count          = var.subnet_count
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Security Group de las instancias. Permite HTTP desde cualquier sitio, SSH
# solo desde la red indicada en my_ip, ICMP solo desde dentro de la VPC y
# cualquier tráfico de salida.
resource "aws_security_group" "sg" {
  name        = "${var.project_name}-sg"
  description = "Security Group para las instancias de ${var.project_name}"
  vpc_id      = aws_vpc.vpc.id

  # HTTP abierto a todo Internet.
  ingress {
    description = "HTTP desde cualquier origen"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH limitado a la red de la variable my_ip.
  ingress {
    description = "SSH desde la red autorizada"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
  }

  # ICMP (ping) permitido solo desde direcciones de la propia VPC.
  ingress {
    description = "ICMP solo desde la VPC"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Salida permitida a cualquier destino.
  egress {
    description = "Todo el trafico de salida"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "${var.project_name}-sg"
    Project = var.project_name
  }
}

# Instancias EC2 públicas. Se crea una instancia por cada combinación de subred
# e instance_count. La instancia se reparte entre las subredes públicas usando
# el módulo (%) y recibe una IP pública.
resource "aws_instance" "public" {
  count                       = var.subnet_count * var.instance_count
  ami                         = var.instance_ami
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public[count.index % var.subnet_count].id
  vpc_security_group_ids      = [aws_security_group.sg.id]
  associate_public_ip_address = true

  tags = {
    Name    = "${var.project_name}-public-${count.index + 1}"
    Project = var.project_name
  }

  # El Internet Gateway debe existir antes de lanzar las instancias públicas.
  depends_on = [aws_internet_gateway.igw]
}

# Instancias EC2 privadas. Se distribuyen entre las subredes privadas y no
# tienen IP pública.
resource "aws_instance" "private" {
  count                       = var.subnet_count * var.instance_count
  ami                         = var.instance_ami
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private[count.index % var.subnet_count].id
  vpc_security_group_ids      = [aws_security_group.sg.id]
  associate_public_ip_address = false

  tags = {
    Name    = "${var.project_name}-private-${count.index + 1}"
    Project = var.project_name
  }
}

# Bucket S3 que solo se crea cuando create_s3_bucket es true. El nombre incluye
# el nombre del proyecto en minúsculas y el identificador de la cuenta para que
# sea único en todo AWS.
resource "aws_s3_bucket" "bucket" {
  count  = var.create_s3_bucket ? 1 : 0
  bucket = "${lower(var.project_name)}-${data.aws_caller_identity.current.account_id}"

  tags = {
    Name    = "${var.project_name}-bucket"
    Project = var.project_name
  }
}

# Bloquea cualquier acceso público al bucket para mantenerlo privado.
resource "aws_s3_bucket_public_access_block" "bucket" {
  count  = var.create_s3_bucket ? 1 : 0
  bucket = aws_s3_bucket.bucket[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
