# opa_client.py

import httpx

OPA_URL = "http://localhost:8181/v1/data/td/authorization/policy_decision_document/allow?explain=notes"

async def query_opa(input_data: dict):
    async with httpx.AsyncClient() as client:
        response = await client.post(OPA_URL, json={"input": input_data})
        return response.json().get("result", False)
