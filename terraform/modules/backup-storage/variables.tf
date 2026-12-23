variable "bucket" {
  type = string
}

variable "lock_days" {
  description = "Сколько дней копию нельзя удалить. 0 выключает Object Lock."
  type        = number
  default     = 0
}
