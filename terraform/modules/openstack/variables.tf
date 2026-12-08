variable "instance_config" {
    type = map(list(object({
        name = string
        flavor = string
        volume_size = optional(number, 30)
        volume_type = optional(string, null)
        image = optional(string, "ubuntu22")
        network_uuid = optional(string, "94db2a0a-14a4-4934-896d-a28bbc651b09")
        fixed_ip = optional(string, null)
        security_groups = optional(list(string), ["default"])
        count = optional(number, 1)
        training_reserved = optional(number, 0)
    })))

    validation {
        condition = alltrue(flatten([
            for group_name, instances in var.instance_config : [
                for instance in instances :
                    instance.training_reserved >= 0 &&
                    instance.training_reserved <= instance.count &&
                    floor(instance.training_reserved) == instance.training_reserved &&
                    (group_name == "slurmexecservers" || instance.training_reserved == 0)
            ]
        ]))
        error_message = "training_reserved must be a non-negative integer <= count and may only be non-zero for slurmexecservers."
    }

    validation {
        condition = !contains(keys(var.instance_config), "slurmexecservers") || anytrue([
            for instance in lookup(var.instance_config, "slurmexecservers", []) :
                instance.count > instance.training_reserved
        ])
        error_message = "At least one slurmexecservers node must remain unreserved for the main partition."
    }
}

variable "ip_config" {
    type = list(object({
        ip = string
        attach_to = string
    }))
}

variable "volume_config" {
    type = map(list(object({
        name = string
        type = string
        fstype = optional(string, "ext4")
        size = number
    })))
}
 
locals {
    images = {
        "ubuntu22" = "Ubuntu-22.04.2-Jammy-x64-2023-02"
        "ubuntu24" = "Ubuntu-24.04-Noble-x64-2024-06"
    }
    uuids = {
        "ubuntu22" = "db73980e-1f9c-441e-8268-c1881f99c8ef"
        "ubuntu24" = "4bbcc0b8-a3b5-4d14-8809-402fd88c547a"
    }
    flat_instance_config = flatten([
      for group_name, instances in var.instance_config : [
        for instance in instances : [
          for i in range(instance.count) : {
            name = instance.count==1 ? instance.name: "${instance.name}${i}"
            flavor = instance.flavor
            volume_size = instance.volume_size
            volume_type = instance.volume_type
            image = local.images[instance.image]
            image_uuid = local.uuids[instance.image]
            network_uuid = instance.network_uuid
            fixed_ip = instance.fixed_ip
            security_groups = instance.security_groups
            group_name = group_name
        }
      ]
    ]
  ])
}

variable "openstack" {
    type = object({
        auth_url = string
        region = string
    })
    default = {
        auth_url = "https://beluga.cloud.computecanada.ca:5000/v3"
        region = "RegionOne"
    }
}

variable "INSTANCE_NAME_PREFIX" {
  type    = string
}

variable "USERNAME" {
  type    = string
}

variable "CLUSTER_NAME" {
  type    = string
}

variable "PUBLIC_KEY" {
  type    = string
}

variable "project_name" {
  type    = string
}
