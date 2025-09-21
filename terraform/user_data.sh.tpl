#!/bin/bash
# update system
yum update -y
# install Java 21, because Fiji needs it
sudo yum install java-21-amazon-corretto-headless -y

# download Fiji installation from S3

# download the script from S3