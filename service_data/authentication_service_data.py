# tenant:user to tenant:role mapping
tenant_user_to_tenant_role_map = {
    "tenantA:user123": ["tenantA:petstore_manager"],
    "tenantA:user234": ["platform_managed:petstore_admin", "tenantA:petstore_manager"],
    "tenantB:user456": ["tenantB:petstore_veterinarian"],
    "tenantC:user789": ["tenantC:petstore_pet_owner"],
}
