import time
from fastapi import FastAPI, HTTPException
import httpx
from pydantic import BaseModel
import jwt
from service_data.authentication_service_data import tenant_user_to_tenant_role_map


class Claims(BaseModel):
    tenant: str
    sub: str

class Role(BaseModel):
    name: str
    policies: list

app = FastAPI(
    title="Authentication Service",
    description="Authenticates users and issues tokens (e.g. Keycloak, Auth0, Ping Identity, and AWS Cognito)",
    version="1.0.0",
    docs_url="/docs"
)




def generate_jwt(claims: Claims, secret='top_secret', algorithm='HS256'):
    """
    Generate a JWT token with the provided claims, secret and algorithm.

    Args:
        claims (dict): The claims to include in the JWT.
        secret (str): The secret to use for encoding the JWT.
        algorithm (str): The algorithm to use for encoding the JWT.

    Returns:
        str: The encoded JWT.
    """
    claims = claims.model_dump()
    claims["iat"] = int(time.time())
    token = jwt.encode(claims, secret, algorithm=algorithm)
    return token

@app.post("/api/generate_token/")
async def generate_token_endpoint(claims: Claims):
    token = generate_jwt(claims)
    tenant_user_id = f"{claims.tenant}:{claims.sub}"
    tenant_roles = tenant_user_to_tenant_role_map[tenant_user_id] if tenant_user_id in tenant_user_to_tenant_role_map else []
    if not tenant_roles:
        raise HTTPException(status_code=401, detail="User not found")
    async with httpx.AsyncClient() as client:
        response = await client.post(
            "http://localhost:8002/api/user-roles-policies/set-user-to-roles-mapping",  # Replace with actual RBAC service URL
            headers={"Authorization": f"{token}"},
            json=tenant_roles,
        )
    if response.status_code != 200:
        print(response)
        raise HTTPException(status_code=500, detail="Failed to register user roles and policies")
    return {"token": token}


@app.get("/api/user-role-mappings/")
async def get_user_role_mappings():
    return tenant_user_to_tenant_role_map


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="127.0.0.1", port=8003)
