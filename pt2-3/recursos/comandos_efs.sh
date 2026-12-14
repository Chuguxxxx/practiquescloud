#!/bin/bash
# ============================================================
# Lab 2 - Introducing Amazon EFS
# Ejecutar DENTRO de la instancia EC2 (Amazon Linux) del lab
# ============================================================

# 1) Instalar el cliente/helpers de EFS
sudo yum install -y amazon-efs-utils
# En Amazon Linux 2023 seria:
# sudo dnf install -y amazon-efs-utils

# 2) Crear el punto de montaje
sudo mkdir -p /home/ec2-user/efs

# 3) Montar el sistema de archivos
#    Sustituye fs-XXXXXXXX por el ID real y usa el comando exacto
#    que muestra el boton "Attach" del sistema EFS en la consola.
sudo mount -t efs -o tls fs-XXXXXXXX:/ /home/ec2-user/efs

# 4) Comprobar que esta montado
df -hT
mount | grep efs

# 5) Prueba de escritura/lectura compartida (opcional, muy recomendable)
echo "Hola desde $(hostname) - $(date)" | sudo tee /home/ec2-user/efs/prueba.txt
cat /home/ec2-user/efs/prueba.txt
