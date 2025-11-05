import requests
import pytest


def test_petstore_api_authorized():
    # Call your authorization service to get a JWT
    data = {'tenant': 'tenantA', 'sub': 'user123'}
    auth_response = requests.post(
        'http://127.0.0.1:8003/api/generate_token', json=data)
    auth_response.raise_for_status()  # Ensure we got a successful response
    jwt = auth_response.json()['token']

    # Use the JWT to make a request to the Petstore API
    headers = {'Authorization': jwt}
    petstore_response = requests.get(
        'http://127.0.0.1:8001/pets', headers=headers)

    # Check the response status code
    assert petstore_response.status_code == 200, "Should get a 200 OK response"


def test_petstore_api_unauthorized():
    # Call your authorization service to get a JWT
    data = {'tenant': 'tenantA', 'sub': 'user123'}
    auth_response = requests.post(
        'http://127.0.0.1:8003/api/generate_token', json=data)
    auth_response.raise_for_status()  # Ensure we got a successful response
    jwt = auth_response.json()['token']

    # Use the JWT to make a request to the Petstore API
    headers = {'Authorization': jwt}
    data = {
        "roles": {
            "petstore_manager": {
                "policies": [
                    {
                        "effect": "allow",
                        "actions": [
                            "petstore:listPets"
                        ],
                        "resources": [
                            "pet:*"
                        ],
                        "conditions": None
                    },
                    {
                        "effect": "allow",
                        "actions": [
                            "petstore:updatePet"
                        ],
                        "resources": [
                            "pet:*"
                        ],
                        "conditions": None
                    }
                ]
            }
        }
    }

    authorization_service_response = requests.post(
        'http://127.0.0.1:8002/api/user-roles-policies/set-my-roles-policies', json=data, headers=headers)

    # Check the response status code
    assert authorization_service_response.status_code == 200, "Should get a 200 OK response"

    petstore_response = requests.get(
        'http://127.0.0.1:8001/pets', headers=headers)

    # Check the response status code
    assert petstore_response.status_code == 200, "Should get a 200 OK response"

    petstore_response = requests.get(
        'http://127.0.0.1:8001/pets/123', headers=headers)

    # Check the response status code
    assert petstore_response.status_code == 403, "Should get a 403 Forbidden response"

    data = {
        "roles": {
            "petstore_manager": {
                "policies": [
                    {
                        "effect": "allow",
                        "actions": [
                            "petstore:listPets",
                            "petstore:describePet"
                        ],
                        "resources": [
                            "pet:*"
                        ],
                        "conditions": None
                    },
                    {
                        "effect": "deny",
                        "actions": [
                            "petstore:describePet"
                        ],
                        "resources": [
                            "pet:456"
                        ],
                        "conditions": None
                    }
                ]
            }
        }
    }

    authorization_service_response = requests.post(
        'http://127.0.0.1:8002/api/user-roles-policies/set-my-roles-policies', json=data, headers=headers)

    # Check the response status code
    assert authorization_service_response.status_code == 200, "Should get a 200 OK response"

    petstore_response = requests.get(
        'http://127.0.0.1:8001/pets', headers=headers)

    # Check the response status code
    assert petstore_response.status_code == 200, "Should get a 200 OK response"

    petstore_response = requests.get(
        'http://127.0.0.1:8001/pets/123', headers=headers)

    # Check the response status code
    assert petstore_response.status_code == 200, "Should get a 200 Forbidden response"

    petstore_response = requests.get(
        'http://127.0.0.1:8001/pets/456', headers=headers)

    # Check the response status code
    assert petstore_response.status_code == 403, "Should get a 403 Forbidden response"
