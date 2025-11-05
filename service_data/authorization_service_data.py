# roles_policies_data.py
# contains all available roles and associated policies for each tenant and the global defaults

roles_policies_data_storage = {
    "platform_managed": {
        "roles": {
            "managed_petstore_admin": {
                "policies": [
                    {
                        "effect": "allow",
                        "actions": ["petstore:*"],
                        "resources": ["*"],
                        "conditions":  None
                    }
                ]
            },
            "managed_petstore_user": {
                "policies": [
                    {
                        "effect": "allow",
                        "actions": ["petstore:listPets", "petstore:describePet"],
                        "resources": ["pet:*"],
                        "conditions":  None
                    }
                ]
            }
        }
    },
    "tenantA": {
        "roles": {
            "petstore_manager": {
                "policies": [
                    {
                        "effect": "allow",
                        "actions": ["petstore:listPets", "petstore:describePet"],
                        "resources": ["pet:*"],
                        "conditions":  None
                    },
                    {
                        "effect": "allow",
                        "actions": ["petstore:updatePet"],
                        "resources": ["pet:*"],
                        "conditions":  None
                    }
                ]
            },
            "petstore_veterinarian": {
                "policies": [
                    {
                        "effect": "allow",
                        "actions": ["petstore:listPets", "petstore:describePet"],
                        "resources": ["pet:*"],
                        "conditions":  None
                    },
                    {
                        "effect": "allow",
                        "actions": ["petstore:modifyHealthRecord"],
                        "resources": ["pet:*"],
                        "conditions":  None
                    }
                ]
            },
            "petstore_pet_owner": {
                "policies": [
                    {
                        "effect": "allow",
                        "actions": ["petstore:describePet"],
                        "resources": ["pet:*"],
                        "conditions":  None
                    }
                ]
            }
        }
    },
    "tenantB": {
        "roles": {
            "petstore_veterinarian": {
                "policies": [
                    {
                        "effect": "allow",
                        "actions": ["petstore:listPets", "petstore:describePet"],
                        "resources": ["pet:*"],
                        "conditions":  None
                    },
                    {
                        "effect": "allow",
                        "actions": ["petstore:modifyHealthRecord"],
                        "resources": ["pet:*"],
                        "conditions":  None
                    }
                ]
            },
        }
    },
    "tenantC": {
        "roles": {
            "petstore_pet_owner": {
                "policies": [
                    {
                        "effect": "allow",
                        "actions": ["petstore:listPets"],
                        "resources": ["pet:*"],
                        "conditions": None
                    },
                    {
                        "effect": "deny",
                        "actions": ["petstore:describePet"],
                        "resources": ["pet:*"],
                        "conditions": {
                            "StringEquals": {
                                "pet:owner": "${jwt:sub}"
                            }
                        }
                    }
                ]
            }
        }
    }
}
