# Pt2.3 — Almacenamiento y computación en AWS (S3 y EFS)

**Alumno:** Martin Alejandro Tapayuri Vasquez
**Grupo:** ASIX2
**Módulo:** Cloud Computing
**Centro:** INS Provençana
**Curso:** 2026-2027
**Región:** `us-east-1` (N. Virginia)

---

## 1. Objetivo

Completar las dos actividades de la práctica Pt2.3 de AWS Academy:

- **Lab 1 (S3):** montar un sitio web estático para el Café con versionado, ciclo de vida y replicación cross-Region.
- **Lab 2 (EFS):** crear un sistema de archivos EFS, montarlo en la instancia del lab y medir su rendimiento.

En este README se documenta el proceso completo, los archivos usados y las respuestas del cuestionario. Las capturas de la puntuación de cada lab son el entregable que se sube a Moodle.

---

## 2. Estructura de la carpeta

```text
pt2-3/
├── README.md                  ← este documento
├── static-website/            ← archivos oficiales del lab S3 (v1, sin tocar)
│   ├── index.html
│   ├── css/styles.css
│   └── images/*.png
├── web_v2/index.html          ← versión 2 (colores cambiados) para la tarea 5
├── web_v3/index.html          ← versión 3 (colores + año) para la tarea 7
├── recursos/
│   ├── politica_publica.json  ← bucket policy (cambia NOMBRE-DEL-BUCKET)
│   ├── lifecycle.json         ← lifecycle policy (si usas AWS CLI)
│   └── comandos_efs.sh        ← chuleta de comandos del lab de EFS
└── .gitignore                 ← excluye el ZIP original del lab
```

Los archivos de `static-website/` son los **mismos** que reparte el lab. El ZIP original (`static-website.zip`) no se sube al repositorio porque es un artefacto descargado y su contenido ya está descomprimido en esta carpeta.

---

## 3. Práctica del documento **`Còpia de asix2opt_cloud_ra1ra2_pt2.3`**:

| # | Actividad | Puntos | Entrega |
|---|-----------|--------|---------|
| 1 | **Module 4 – Adding a Storage Layer with Amazon S3** · Challenge lab: *Creating a Static Website for the Café* (60 min) | 5 | Captura de la puntuación dentro del documento → PDF → Moodle |
| 2 | **Module 5 – Adding a Compute Layer Using Amazon EC2** · Guided lab: *Introducing Amazon Elastic File System (EFS)* (30 min) | 5 | Captura de la puntuación dentro del documento → PDF → Moodle |

> ⚠️ **Lo importante:** las dos capturas tienen que hacerse **antes de cerrar/terminar el lab**. Al terminar la sesión de AWS Academy se borran los recursos y la pantalla de puntuación desaparece.

---

# LAB 1 — Static Website for the Café (S3)

**Duración estimada:** 60 min · **Región:** `us-east-1` (N. Virginia)

### Lo que vas a construir

Un sitio web estático en S3 + versionado + ciclo de vida + replicación cross-Region (DR).

---

## Tarea 1 — Descargar los archivos

Ya los tienes en `static-website/`. Comprueba que ves:

- `index.html`
- carpeta `css/` con `styles.css`
- carpeta `images/` con 7 PNG

---

## Tarea 2 — Crear el bucket y activar el hosting estático

1. Consola AWS → **S3** → **Create bucket** (Crear bucket).
2. Rellena (consola nueva 2026):
   - **Región de AWS:** **US East (N. Virginia) us-east-1**.
   - **Tipo de bucket:** **Uso general** (NO elijas *Directorio*: no sirve para hosting web).
   - **Espacio de nombres del bucket:** **Espacio de nombres global** (no el regional de la cuenta).
   - **Nombre del bucket:** algo único, p. ej. `cafe-static-TU-NOMBRE-2026` (solo minúsculas, números y guiones).
   - **Copiar la configuración del bucket existente:** déjalo vacío.
   - **Propiedad de objetos:** **ACL habilitadas** → si aparece la subopción, **Preferido por el propietario del bucket**.
   - **Bloquear todo el acceso público:** **desmarca** la casilla y acepta la advertencia.
   - **Versionado del bucket:** déjalo **deshabilitado** (se activa en la Tarea 5).
   - **Cifrado:** deja el predeterminado (SSE-S3).
   - **Object Lock:** desactivado.
   - **Create bucket**.
3. Entra en el bucket → pestaña **Properties** → abajo **Static website hosting** → **Edit**:
   - **Static website hosting:** **Enable**
   - **Hosting type:** *Host a static website*
   - **Index document:** `index.html`
   - **Error document:** déjalo **vacío** (esta versión del lab solo pide `index.html`).
   - **Save changes**.
4. Copia la **Bucket website endpoint** (algo como `http://cafe-static-...s3-website-us-east-1.amazonaws.com`). La usarás al final.

> 💡 Si al crear el bucket no ves la opción de ACLs, elige *Bucket owner enforced* y sigue: la bucket policy de la tarea 4 funciona igual.

---

## Tarea 3 — Subir el contenido

1. Entra en el bucket → pestaña **Objects** → **Upload**.
2. Arrastra **el contenido** de la carpeta `static-website/`:
   - `index.html`
   - la carpeta `css`
   - la carpeta `images`
3. **Muy importante:** que queden como `css/styles.css` y `images/...`, **no** dentro de una carpeta `static-website/`. Si arrastras la carpeta entera, borra la carpeta superior en la cola de subida y deja solo su contenido.
4. **Upload** → espera a que termine.
5. Abre el endpoint del sitio en otra pestaña. De momento dará **403 Access Denied** (es normal: falta la política pública).

> ❓ **Pregunta 1 del cuestionario:** *«Al visualizar el sitio web después de la Tarea 3, ¿puede ver la página en el navegador?»*
> **Respuesta: NO.** El bucket aún no tiene política pública; solo se verá después de la Tarea 4. (Si a ti te sale la web ya, algo has hecho de más; lo normal es 403).

---

## Tarea 4 — Bucket policy de lectura pública

1. Bucket → pestaña **Permissions** → **Block public access (bucket settings)** → **Edit** → **desmarca** todo → **Save changes** → confirma con `confirm`.
2. En la misma pestaña → **Bucket policy** → **Edit**.
3. Pega esto (cambia `NOMBRE-DEL-BUCKET` por el tuyo, **sin** `arn:aws:s3:::` delante del nombre):

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "PublicReadGetObject",
      "Effect": "Allow",
      "Principal": "*",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::NOMBRE-DEL-BUCKET/*"
    }
  ]
}
```

4. **Save changes**. Debe aparecer la etiqueta **Public**.
5. Recarga el endpoint: ahora se ve la web del café. ✅

📸 *Puedes ir haciendo capturas de pantalla de cada tarea; al final solo necesitas la de la puntuación, pero ayudan si algo falla.*

---

## Tarea 5 — Activar versionado y crear la versión 2

1. Bucket → **Properties** → **Bucket Versioning** → **Edit** → **Enable** → **Save changes**.
2. Sube la **versión 2** de `index.html`:
   - Usa `web_v2/index.html` (ya tiene los 3 cambios de color: `aquamarine → gainsboro` x2 y `orange → cornsilk`).
   - Bucket → **Upload** → **Add files** → selecciona `web_v2/index.html` → **Upload**.
   - Se sobrescribe el objeto `index.html` (mismo nombre).
3. Recarga la web: los colores han cambiado.
4. En el bucket activa **Show versions** (interruptor arriba a la derecha). Deben aparecer **2 versiones** de `index.html`.

> Si prefieres hacerlo a mano: abre `static-website/index.html`, busca `bgcolor="aquamarine"` (2 veces) y cámbialo por `gainsboro`; busca `bgcolor="orange"` y cámbialo por `cornsilk`. Guarda y vuelve a subir el archivo con el nombre `index.html`.

> ❓ **Pregunta 2 del cuestionario:** *«¿Cuál es otra forma de garantizar la máxima protección y evitar la eliminación accidental de una versión conservada?»*
> **Respuesta: habilitar MFA Delete** (S3 MFA Delete). Es la función de S3 que exige un código MFA para **borrar permanentemente una versión** o cambiar el estado del versionado. *(Object Lock también protege, pero lo que pide el lab aquí es MFA Delete).*

---

## Tarea 6 — Lifecycle (2 reglas)

Bucket → **Management** → **Lifecycle rules** → **Create lifecycle rule**.

**Regla 1 — mover versiones antiguas a Standard-IA a los 30 días**
- **Lifecycle rule name:** `MoverVersionesAntiguasAStandardIA`
- **Choose a rule scope:** *Apply to all objects in the bucket* → marca la casilla de confirmación.
- **Lifecycle rule actions:** marca **Transition noncurrent versions of objects between storage classes**.
- **Transition noncurrent versions of objects between storage classes:**
  - **Storage class transitions:** *Standard-IA*
  - **Days after object becomes noncurrent:** `30`
- No marques expiración → **Create rule**.

**Regla 2 — borrar versiones antiguas a los 365 días**
- **Lifecycle rule name:** `EliminarVersionesAntiguas`
- **Scope:** *Apply to all objects in the bucket*.
- **Actions:** marca **Expire noncurrent versions of objects**.
- **Days after objects become noncurrent:** `365`
- **Create rule**.

Deben quedar **2 reglas** en la lista. ✅

> Alternativa por CLI (solo si el lab te da credenciales y `aws` configurado):
> `aws s3api put-bucket-lifecycle-configuration --bucket NOMBRE-DEL-BUCKET --lifecycle-configuration file://recursos/lifecycle.json`

---

## Tarea 7 — Replicación cross-Region (DR)

1. **Crea el bucket destino en otra región**, p. ej. `us-west-2` (Oregon):
   - S3 → **Create bucket** → nombre `cafe-static-TU-NOMBRE-2026-replica` → Region **US West (Oregon) us-west-2** → **Create bucket**.
   - Entra → **Properties** → **Bucket Versioning** → **Enable**.
2. Vuelve al bucket **origen** → **Management** → **Replication rules** → **Create replication rule**:
   - **Replication rule name:** `ReplicarCafe`
   - **Status:** **Enabled**
   - **Source bucket:** *Apply to all objects in the bucket*
   - **Destination:** *Choose a bucket in this account* → **Browse S3** → selecciona el bucket destino.
   - **IAM role:** elige **CafeRole** (el lab lo crea). Si no aparece, deja *Create new role*.
   - **Save** → si avisa, confirma.
   - Cuando pregunte **«¿Replicar objetos existentes?»** → **NO** (tal como pide el lab).
3. ❓ **Pregunta 3:** *«¿Observa los objetos del bucket fuente en el bucket de destino?»*
   **Respuesta: NO.** Al elegir *No* en “replicar objetos existentes”, los objetos que ya estaban (v1 y v2) **no** se copian; la replicación solo afecta a lo que se suba **a partir de ahora**.
4. **Sube la versión 3** de `index.html` (`web_v3/index.html`, colores + año 2026):
   - Bucket origen → **Upload** → `web_v3/index.html` → **Upload**.
5. Comprueba:
   - Origen → **Show versions** → deben aparecer **3 versiones** de `index.html`.
   - Destino → **Objects** → debe aparecer `index.html` (la replicación puede tardar 1–2 min; refresca).
6. **Borra la última versión en el bucket origen**:
   - Origen → activa **Show versions** → selecciona la **versión más reciente** de `index.html` → **Delete** → confirma.
   - (También vale borrar el objeto sin “Show versions”: crea un *delete marker*, pero no borra la copia del destino).
7. ❓ **Pregunta 4:** *«¿La versión que acaba de eliminar del bucket fuente también quedó eliminada del bucket de destino?»*
   **Respuesta: NO.** S3 **no replica el borrado de una versión concreta**: la copia sigue en el bucket destino. Esa es precisamente la gracia del DR: si alguien borra en origen, la réplica te salva. (Además, por defecto tampoco se replican los *delete markers*).
8. Abre de nuevo el endpoint del sitio para confirmar que sigue funcionando.

> 💡 Si borras “el objeto” en vez de una versión, el sitio dejará de verse en origen (delete marker), pero el objeto y sus versiones seguirán existiendo en el bucket destino. Si borras una **versión concreta** con *Show versions*, el sitio sigue funcionando con la versión anterior.

---

## Resumen del cuestionario (Lab 1)

| Pregunta | Respuesta | Por qué |
|---|---|---|
| 1. ¿Puede ver la página tras la Tarea 3? | **No** | Todavía no hay bucket policy pública: el endpoint devuelve 403. |
| 2. ¿Otra forma de máxima protección contra borrado accidental de una versión? | **MFA Delete** | Exige código MFA para borrar permanentemente una versión o cambiar el versionado. |
| 3. ¿Ve los objetos del bucket origen en el destino? | **No** | Elegiste **No** a “replicar objetos existentes”; solo se replica lo nuevo. |
| 4. ¿La versión borrada en origen también se borra en destino? | **No** | S3 no replica el borrado de una versión concreta; la réplica se conserva (DR). |

> El cuestionario está en **AWS Details → Access the multiple choice questions**. Puedes corregir respuestas y volver a pulsar **Submit**; para la nota cuenta la **última** entrega.

---

## Cierre del Lab 1

1. Revisa que están las 7 tareas hechas y responde las 4 preguntas del cuestionario.
2. En la página del lab (AWS Academy) pulsa **Submit**.
3. Cuando pregunte, confirma con **Yes**.
4. Espera a que aparezca **Grades** con el puntaje por tarea.
5. **Captura la pantalla de Grades/score** (p. ej. `7/7` o `100%`).
6. Guarda la captura como `lab1_s3_score.png`.

---

# LAB 2 — Introducing Amazon EFS

**Duración estimada:** 30 min

> En este lab AWS Academy ya te da una **instancia EC2 Amazon Linux** (“Lab Instance”), una **Lab VPC** y el security group **`EFSClient`** (el de la instancia). No crees instancias.

## Tarea 1 — Security group para EFS

1. Consola → **EC2** → **Security Groups**.
2. Localiza el security group **`EFSClient`** y copia su **Security group ID** (`sg-...`).
3. **Create security group**:
   - **Security group name:** `EFS Mount Target`
   - **Description:** `Inbound NFS access from EFS clients`
   - **VPC:** la **Lab VPC**.
4. **Inbound rules** → **Add rule**:
   - **Type:** `NFS`
   - **Protocol:** `TCP`
   - **Port range:** `2049`
   - **Source:** **Custom** → pega el **ID de `EFSClient`** que copiaste.
5. **Create security group**.

---

## Tarea 2 — Crear el sistema de archivos EFS

1. Consola → **EFS** → **Create file system** → **Customize**.
2. **Step 1:**
   - **Name (tag):** `Name` = `My First EFS File System`
   - **Enable Automatic backups:** **desmarca**.
   - **Lifecycle management / Transition into IA:** `None`.
   - **Next**.
3. **Step 2 (Network):**
   - **VPC:** **Lab VPC**.
   - En **cada** AZ, **quita/desmarca** el security group `default`.
   - En **cada** AZ, selecciona **`EFS Mount Target`**.
   - **Next**.
4. **Step 3:** **Next**.
5. **Step 4:** revisa y **Create**.
6. Espera a que el file system esté **Available** y los mount targets **Available** (2–3 min; refresca).

---

## Tarea 3 — Conectarte a la instancia EC2

1. En la página del lab, arriba → **AWS Details** → copia el valor de **`InstanceSessionURL`**.
2. Pega esa URL en una pestaña nueva: se abre **Session Manager** con la terminal de la instancia.
3. Ejecuta:

```bash
sudo su -l ec2-user
sudo yum install -y amazon-efs-utils
sudo mkdir efs
```

---

## Tarea 4 — Montar el EFS

1. Consola → **EFS** → **My First EFS File System** → botón **Attach** (arriba a la derecha).
2. Copia **todo** el comando de la sección **Using the NFS client**. Será similar a:

```bash
sudo mount -t nfs4 -o nfsvers=4.1,rsize=1048576,wsize=1048576,hard,timeo=600,retrans=2,noresvport fs-XXXX.efs.us-east-1.amazonaws.com:/ efs
```

3. Pégalo en la terminal y ejecútalo.
4. Comprueba:

```bash
sudo df -hT
```

Debe aparecer una línea `nfs4` montada en `/home/ec2-user/efs`. ✅

---

## Tarea 5 — Rendimiento y CloudWatch

1. Benchmark con `fio` (ya viene instalado en la instancia):

```bash
sudo fio --name=fio-efs --filesize=10G --filename=./efs/fio-efs-test.img \
  --bs=1M --nrfiles=1 --direct=1 --sync=0 --rw=write --iodepth=200 --ioengine=libaio
```

Tarda unos minutos. Fíjate en el resumen del test de **WRITE**.

2. Consola → **CloudWatch** → **All metrics** → **EFS** → **File System Metrics**.
3. Marca **`PermittedThroughput`**. Si no ves la línea, baja el rango de tiempo a **1h**. El pico debe rondar **3G**.
4. Desmarca `PermittedThroughput` y marca **`DataWriteIOBytes`**.
5. Pestaña **Graphed metrics** → **Statistics:** `Sum` → **Period:** `1 Minute`.
6. El pico ronda **7.6G**; divídelo entre **60 s** para obtener el throughput de escritura (B/s).
7. Limpieza opcional: `rm ~/efs/fio-efs-test.img` para no dejar 10 GB.

---

## Cierre del Lab 2

1. Pulsa **Submit** / **End Lab** en la plataforma.
2. **Captura la puntuación** y guárdala como `lab2_efs_score.png`.

---

# Entregable en Moodle

1. Abre el documento de Google que te ha compartido el profesor.
   - Si no puedes editarlo: **Archivo → Hacer una copia** (o descárgalo como `.docx`).
2. Rellena **Nom i cognoms**.
3. Pega las dos capturas:
   - Captura de la puntuación del **Lab 1 (S3)** debajo de su actividad.
   - Captura de la puntuación del **Lab 2 (EFS)** debajo de la suya.
4. **Archivo → Descargar → Documento PDF (.pdf)**.
5. Nombra el archivo, por ejemplo: `Pt2.3_ASIX2_TuNombreApellido.pdf`.
6. Súbelo a Moodle en la tarea **Pt2.3**.

---

# Problemas típicos y solución rápida

| Síntoma | Causa / solución |
|---|---|
| El endpoint da **403 Access Denied** | Falta la bucket policy pública o el bloqueo de acceso público sigue activo. Revisa tareas 4. |
| La web se ve sin CSS/imágenes | Las carpetas `css/` e `images/` no se subieron con la estructura correcta. Vuelve a subirlas conservando la ruta. |
| No aparece “Static website hosting” | El bucket tiene el bloqueo público activo o estás en la pestaña equivocada (es **Properties**). |
| El bucket policy da error `Policy has invalid resource` | El `Resource` debe ser `arn:aws:s3:::NOMBRE-DEL-BUCKET/*` (sin `arn:aws:s3:::` repetido en el nombre). |
| La replicación no pasa de `Pending` | El bucket destino debe tener **versioning** y estar en **otra región**; el rol `CafeRole` debe existir. Espera 1–2 min y refresca. |
| `mount: unknown filesystem type 'efs'` | Falta `amazon-efs-utils`: `sudo yum install -y amazon-efs-utils`. |
| El montaje EFS da **timeout** | Security group del mount target sin inbound TCP 2049 desde el SG de la instancia, o instancia/EFS en VPC distinta. |
| `fio: command not found` | En algunas AMIs no viene: `sudo yum install -y fio`. |
| No veo la puntuación | Pulsa **Submit/End Lab** en la página del lab; si aun así no aparece, captura también la pantalla final de tareas completadas y el gradebook del curso. |
