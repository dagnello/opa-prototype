from fastapi import FastAPI, Depends, HTTPException
from jose import jwt
from typing import Any, Dict, List
from fastapi.security import APIKeyHeader
from service_data.authorization_service_data import roles_policies_data_storage

app = FastAPI(
    title="Authorization Service",
    description="This service is responsible for defining and managing roles and their associated policies. It enables authorized users to create, update, and delete roles and policies.",
    version="1.0.0",
    docs_url="/docs"
)

SECRET_KEY = "top_secret"
ALGORITHM = "HS256"

# Define the header where the JWT will be sent
api_key_header = APIKeyHeader(name="Authorization")

# contains emphemeral tenant:user to role mapping
tenant_user_to_role_map_cache = {}

def get_current_user(api_key: str = Depends(api_key_header)) -> dict:
    try:
        token = api_key
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        return payload
    except (IndexError, jwt.JWTError):
        raise HTTPException(status_code=401, detail="Invalid or missing token")


@app.get("/api/roles-policies", description="Returns a list of avaialble roles with policies")
def get_available_roles_policies(token: dict = Depends(get_current_user)):
    tenant_id = token.get("tenant")
    return {"roles": {**roles_policies_data_storage["platform_managed"]["roles"], **roles_policies_data_storage[tenant_id]["roles"]}}


@app.get("/api/user-roles-policies", description="Returns the roles and policies assigned to the current user")
def get_user_roles_policies(token: dict = Depends(get_current_user)):
    tenant_id = token.get("tenant")
    user_id = token.get("sub")  # 'sub' is typically the user identifier in JWT
    rbac_tenant_user_id = f"{tenant_id}:{user_id}"
    if rbac_tenant_user_id in tenant_user_to_role_map_cache:
        # Logic to find and return user-specific RBAC data
        return tenant_user_to_role_map_cache[rbac_tenant_user_id]
    raise HTTPException(status_code=404, detail="RBAC data not found")


@app.post("/api/user-roles-policies/set-my-roles-policies", description="Set the roles and policies for the current user")
def set_roles_policies(roles: Dict[str, Any], token: dict = Depends(get_current_user)):
    tenant_id = token.get("tenant")
    user_id = token.get("sub")
    rbac_tenant_user_id = f"{tenant_id}:{user_id}"
    tenant_user_to_role_map_cache[rbac_tenant_user_id] = roles
    return {"detail": "Roles configured successfully"}


@app.post("/api/user-roles-policies/set-user-to-roles-mapping", description="Set the user to roles mapping for the current user")
def set_user_to_roles_mapping(tenant_to_roles_list: List[str], token: dict = Depends(get_current_user)):
    tenant_id = token.get("tenant")
    user_id = token.get("sub")
    rbac_tenant_user_id = f"{tenant_id}:{user_id}"
    tenant_user_to_role_map_cache[rbac_tenant_user_id] = tenant_to_roles_list
    ephemeral_tenant_user_to_roles_map = {"roles": {}}

    for tenant_to_role in tenant_to_roles_list:
        tenant, role = tenant_to_role.split(":")
        ephemeral_tenant_user_to_roles_map["roles"][role] = roles_policies_data_storage[tenant]["roles"][role]

    tenant_user_to_role_map_cache[rbac_tenant_user_id] = ephemeral_tenant_user_to_roles_map

    return {"detail": "User-Role mapping configured successfully"}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="127.0.0.1", port=8002)
