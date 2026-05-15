variable "name_prefix" {
  type    = string
  default = "banking"
}

variable "environment" {
  type    = string
  default = "nonprod"
}

variable "location" {
  type    = string
  default = "East US"
}

variable "address_space_hub" {
  type    = string
  default = "10.0.0.0/16"
}

variable "address_space_spoke" {
  type    = string
  default = "10.2.0.0/16"
}

variable "project_name" {
  type    = string
  default = "banking-platform"
}

variable "kubernetes_version" {
  type    = string
  default = "1.28"
}

variable "tags_extra" {
  type    = map(string)
  default = {}
}