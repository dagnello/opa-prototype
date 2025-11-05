from fastapi import FastAPI, Depends, HTTPException, status, Header
from typing import Optional, List
from fastapi.security import APIKeyHeader
from pydantic import BaseModel
from opa_client import query_opa
import jwt
import os

app = FastAPI(
    title="Petstore Service",
    description="A simple petstore service with RBAC and OPA integration",
    version="1.0.0",
    docs_url="/docs"
)

security_scheme = APIKeyHeader(name="Authorization", auto_error=False)


SECRET_KEY = os.getenv("JWT_SECRET", "top_secret")

# Mock data: list of pets by tenant
pets_by_tenant = {
    "tenantA": {
        123: {"id": 123, "name": "Fido", "owner": "user123", "status": "in_store"},
        234: {"id": 234, "name": "Whiskers", "owner": "user124", "status": "appointment"},
        456: {"id": 456, "name": "Zelda", "owner": "user124", "status": "at_home"}
    },
    "tenantB": {
        789: {"id": 789, "name": "Rover", "owner": "user125", "status": "at_home"}
    },
    "tenantC": {
        112: {"id": 112, "name": "Aslan", "owner": "user126", "status": "at_home"}
    },
}

class PetAttributes(BaseModel):
    name: str
    owner: str
    status: str

class Pet(PetAttributes):
    id: int


def get_current_user(api_key: str = Depends(security_scheme)):
    token = api_key
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=["HS256"])
        return {"claims": payload, "jwt": token}
    except jwt.PyJWTError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token")


@app.get("/pets", description="Returns a list of Pets", response_model=List[Pet])
async def list_pets(user_jwt: dict = Depends(get_current_user)):
    tenant_id = user_jwt["claims"]["tenant"]
    opa_input = {
        "jwt": user_jwt["jwt"],
        "tenant_id": tenant_id,
        "service": "petstore",
        "action": "listPets",
        "resource": "pet:*",
        "extra_data": {"pet:status": "in_store"}
    }
    allowed = await query_opa(opa_input)
    if not allowed:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN, detail="Access denied")

    return list(pets_by_tenant.get(tenant_id, {}).values())


@app.get("/pets/{pet_id}", description="Returns the details of a specific Pet", response_model=Pet)
async def describe_pet(pet_id: int, user_jwt: dict = Depends(get_current_user)):
    tenant_id = user_jwt["claims"]["tenant"]

    opa_input = {
        "jwt": user_jwt["jwt"],
        "tenant_id": tenant_id,
        "service": "petstore",
        "action": "describePet",
        "resource": f"pet:{pet_id}",
        "extra_data": {"pet:status": "in_store"}
    }

    allowed = await query_opa(opa_input)
    if not allowed:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN, detail="Access denied")

    pet = pets_by_tenant.get(tenant_id, {}).get(pet_id)
    if not pet:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Pet not found")

    return pet


@app.put("/api/pets/{pet_id}", description="Update the details of a specific Pet", response_model=Pet)
async def update_pet(pet_id: int, petChanges: PetAttributes, user_jwt: dict = Depends(get_current_user)):
    tenant_id = user_jwt["claims"]["tenant"]

    opa_input = {
        "jwt": user_jwt["jwt"],
        "tenant_id": tenant_id,
        "service": "petstore",
        "action": "updatePet",
        "resource": f"pet:{pet_id}",
        "extra_data": {}
    }

    allowed = await query_opa(opa_input)
    if not allowed:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN, detail="Access denied")

    pet = pets_by_tenant.get(tenant_id, {}).get(pet_id)
    if not pet:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Pet not found")

    pet.update(petChanges.model_dump())
    pet["id"] = pet_id
    return pet

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="127.0.0.1", port=8001)
