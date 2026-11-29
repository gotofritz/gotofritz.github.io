variable "owner" {
  description = "GitHub user or org that owns the repositories."
  type        = string
  default     = "gotofritz"
}

variable "repositories" {
  description = "Existing repositories to manage. Add a name to apply the same settings to another repo."
  type        = set(string)
}
