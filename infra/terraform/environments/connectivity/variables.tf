variable "name_prefix" {
  description = "Short prefix for resource names"
  type        = string
  default     = "banking"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "East US"
}

variable "address_space_hub" {
  description = "CIDR for hub VNet"
  type        = string
  default     = "10.0.0.0/16"
}

variable "project_name" {
  description = "Project name for tags"
  type        = string
  default     = "banking-platform"
}

variable "tags_extra" {
  type        = map(string)
  default     = {}
}
