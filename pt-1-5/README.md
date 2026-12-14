# Práctica Pt1.5: infraestructura en AWS con Terraform

**Módulo:** Cloud Computing  
**Grupo:** ASIX2  
**Autor:** Martin Alejandro Tapayuri Vasquez  
**Centro:** INS Provençana  
**Curso:** 2026-2027

## 1. Descripción de la práctica

En esta práctica se crea una infraestructura básica en AWS utilizando Terraform. El despliegue se realiza en la región `us-east-1` y contiene:

- Una VPC con el rango `10.0.0.0/16`.
- Cuatro subredes: dos públicas y dos privadas, repartidas entre dos zonas de disponibilidad.
- Un Internet Gateway y una tabla de rutas para las subredes públicas.
- Un Security Group con las reglas de HTTP, SSH, ICMP y salida indicadas en el enunciado.
- Cuatro instancias EC2 `t3.micro`: dos públicas con IP pública y dos privadas sin IP pública.
- Un bucket S3 que solo se crea cuando la variable `create_s3_bucket` vale `true`.
- Cinco outputs con los identificadores y las direcciones IP de las instancias, y el nombre del bucket.

Todos los recursos llevan etiquetas con el nombre del proyecto y cada bloque del código tiene un comentario explicativo.

## 2. Estructura del repositorio

```text
practiquescloud
|-- .gitignore
|-- pt-1-5
|   |-- assets
|   |   |-- 01-estructura-proyecto.png
|   |   |-- 02-terraform-init.png
|   |   |-- 03-terraform-validate.png
|   |   |-- 04-terraform-plan.png
|   |   |-- 05-terraform-apply.png
|   |   |-- 06-vpc.png
|   |   |-- 07-subredes.png
|   |   |-- 08-internet-gateway.png
|   |   |-- 09-tabla-rutas.png
|   |   |-- 10-security-group.png
|   |   |-- 11-instancia-ec2.png
|   |   |-- 12-ips-instancia.png
|   |   |-- 13-bucket-s3.png
|   |   |-- 14-terraform-output.png
|   |   |-- 15-plan-sin-s3.png
|   |   |-- 16-repositorio-github.png
|   |-- .terraform.lock.hcl
|   |-- README.md
|   |-- main.tf
|   |-- outputs.tf
|   |-- provider.tf
|   |-- terraform.tfvars.example
|   |-- variables.tf
```

![Estructura del proyecto](assets/01-estructura-proyecto.png)

El archivo `.gitignore` excluye el estado de Terraform, los planes guardados, las variables locales y las claves. El archivo `.terraform.lock.hcl` sí se incluye para fijar la versión del proveedor.

El repositorio ya contenía otras prácticas del módulo. En este documento se describe únicamente la carpeta `pt-1-5`.

Repositorio: <https://github.com/Chuguxxxx/practiquescloud>

## 3. Requisitos previos

- Terraform 1.5 o superior. En esta práctica se ha utilizado Terraform 1.17.3.
- AWS CLI instalado y configurado con las credenciales temporales del laboratorio.
- Una cuenta de AWS Academy Learner Lab con permisos para crear VPC, EC2 y S3.
- El proveedor `hashicorp/aws` en la versión `~> 5.0`. Se ha instalado la versión 5.100.0.

Las credenciales no se escriben en ningún archivo del repositorio. Terraform las lee del perfil de AWS CLI (`~/.aws/credentials`).

## 4. Variables del proyecto

El archivo `variables.tf` define las nueve variables pedidas en el enunciado:

| Variable | Tipo | Valor por defecto | Descripción |
|---|---|---|---|
| `region` | string | `us-east-1` | Región de AWS donde se despliega la infraestructura. |
| `project_name` | string | `asix-pt15` | Nombre del proyecto, usado en etiquetas y nombres. |
| `instance_count` | number | `1` | Número de instancias por cada subred. |
| `subnet_count` | number | `2` | Número de subredes de cada tipo. |
| `instance_type` | string | `t3.micro` | Tipo de instancia EC2. |
| `instance_ami` | string | `ami-0f293769d5acd59b0` | AMI de Amazon Linux 2023 para `us-east-1`. |
| `create_s3_bucket` | bool | `true` | Crea el bucket S3 solo si vale `true`. |
| `vpc_cidr` | string | `10.0.0.0/16` | Rango de direcciones de la VPC. |
| `my_ip` | string | `0.0.0.0/0` | Red autorizada a conectarse por SSH. |

Para un uso real se recomienda copiar `terraform.tfvars.example` a `terraform.tfvars` y cambiar `my_ip` por la IP pública propia seguida de `/32`. El archivo `terraform.tfvars` está ignorado por Git y no se sube al repositorio.

## 5. Despliegue paso a paso

Los comandos se ejecutan dentro de la carpeta `pt-1-5`.

1. Inicializar el proyecto y descargar el proveedor:

   ```bash
   terraform init
   ```

2. Revisar el formato y la sintaxis:

   ```bash
   terraform fmt
   terraform validate
   ```

3. Ver los recursos que se van a crear:

   ```bash
   terraform plan
   ```

4. Aplicar la configuración:

   ```bash
   terraform apply
   ```

5. Consultar los outputs:

   ```bash
   terraform output
   ```

Para desplegar sin el bucket S3 se puede ejecutar:

```bash
terraform plan -var="create_s3_bucket=false"
terraform apply -var="create_s3_bucket=false"
```

En el laboratorio utilizado, los comandos `plan`, `apply` y `destroy` deben añadir `-refresh=false` por la limitación explicada en el apartado 7.

## 6. Verificación y capturas

### Inicialización y validación

`terraform init` descarga el proveedor de AWS y crea el archivo de bloqueo:

![terraform init](assets/02-terraform-init.png)

`terraform validate` confirma que la configuración es válida:

![terraform validate](assets/03-terraform-validate.png)

### Plan y aplicación

El plan inicial muestra 16 recursos para añadir:

![terraform plan](assets/04-terraform-plan.png)

Durante el `apply` se crearon la VPC, las subredes, el Internet Gateway, la tabla de rutas, el Security Group, las cuatro instancias y el bucket S3. Al final apareció el error de lectura del bucket que se explica en el apartado 7:

![terraform apply](assets/05-terraform-apply.png)

### Recursos en la consola de AWS

VPC `asix-pt15-vpc` con el rango `10.0.0.0/16`:

![VPC](assets/06-vpc.png)

Las cuatro subredes, con sus rangos y zonas de disponibilidad:

![Subredes](assets/07-subredes.png)

Internet Gateway `asix-pt15-igw` asociado a la VPC:

![Internet Gateway](assets/08-internet-gateway.png)

Tabla de rutas pública con la ruta `0.0.0.0/0` hacia el Internet Gateway:

![Tabla de rutas](assets/09-tabla-rutas.png)

Security Group con HTTP desde `0.0.0.0/0`, SSH desde la IP autorizada e ICMP desde la VPC:

![Security Group](assets/10-security-group.png)

Las cuatro instancias `t3.micro` en estado `Running`:

![Instancias EC2](assets/11-instancia-ec2.png)

Detalle de una instancia pública con su IP pública, su IP privada y la subred donde está:

![Direcciones IP de la instancia](assets/12-ips-instancia.png)

Bucket S3 `asix-pt15-084683123271` en `us-east-1`, con el bloqueo de acceso público activado:

![Bucket S3](assets/13-bucket-s3.png)

### Outputs y bucket condicional

Salida de `terraform output` con los identificadores, las IP públicas, las IP privadas y el nombre del bucket:

![terraform output](assets/14-terraform-output.png)

Plan con `create_s3_bucket=false`. Se puede comprobar que el bucket y su configuración de acceso público desaparecen del plan y que el output del bucket pasa a `null`:

![Plan sin S3](assets/15-plan-sin-s3.png)

## 7. Limitación del laboratorio con el bucket S3

AWS Academy aplica una política de organización (SCP) que deniega la acción `s3:GetBucketObjectLockConfiguration`. El proveedor de Terraform ejecuta esa lectura siempre que gestiona un recurso `aws_s3_bucket`, tanto al crearlo como al refrescarlo. Por este motivo, el `apply` crea el bucket correctamente, pero después falla al leerlo con este error:

```text
reading S3 Bucket (asix-pt15-084683123271) object lock configuration:
AccessDenied: Access Denied ... explicit deny in a service control policy
```

El error no se debe al código de la práctica, sino a una restricción de la cuenta del laboratorio. Para trabajar con esta limitación se ha hecho lo siguiente:

1. Se comprobó que la política también deniega la lectura en otros buckets de la cuenta.
2. Se creó el bucket y se aplicó su bloqueo de acceso público mediante Terraform.
3. Se retiró la marca de recurso "tainted" que Terraform pone cuando falla una creación.
4. Se usó `-refresh=false` para que Terraform no intente leer el bucket en cada plan.

Con el estado actual, el comando siguiente no muestra ningún cambio pendiente:

```bash
terraform plan -refresh=false
```

El bucket existe y se puede ver en la consola y con AWS CLI. El bloqueo de acceso público también está aplicado. La única operación que no funciona en este laboratorio es el refresco automático del recurso S3.

## 8. Destrucción de recursos y conclusión

Al terminar la práctica se eliminan todos los recursos para no consumir crédito del laboratorio:

```bash
terraform destroy -refresh=false
```

Después se comprueba que no quedan instancias, subredes, VPC ni buckets de la práctica. El bucket S3 está vacío, por lo que se puede eliminar sin borrar objetos.

En esta práctica se ha practicado el uso de variables, `count`, `cidrsubnet()`, etiquetas, condicionales, outputs y dependencias entre recursos. También se ha comprobado que una política de la cuenta puede impedir que Terraform lea un recurso aunque tenga permisos para crearlo, y que conviene documentar este tipo de limitaciones en lugar de ocultarlas.

![Repositorio en GitHub](assets/16-repositorio-github.png)
