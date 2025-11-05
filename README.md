# Open Policy Agent POC

## Table of Contents

- [Running the POC](#running-the-poc)
- [Debugging OPA Policies](#debugging-opa-policies)
- [Dependencies](#dependencies)
- [Future Investigations and POCs](#future-investigations-and-pocs)
- [Appendix](#appendix)
- [References](#references)

This POC demonstrates a multi-tenant platform that utilizes the Open Policy Agent (OPA) for authorization support.

![AuthZ POC Architecture](diagrams/ProposedAuthZArchitecture.png)

The components from the above proposed architecture diagram that are included in this POC are (illustrated in diagram below):

- [Authentication service](./fastapi_authentication_service.py)  - Simulates user authentication and JWT generation
  - [Authentication Service Mock Data](./service_data/authentication_service_data.py) - Mock tenant:user to TDC Role mappings, can be extended to map between BYOIDP tenant group memebership to TDC Role (global and tenant-specific custom roles within the tenant)
- [Authorization service](./fastapi_authorization_service.py)  - Simulates Roles to policies mappings and contains cache of currently authenticated users to roles/policies
  - [Authorization Service Mock Data](./service_data/authorization_service_data.py) - Mock TDC Roles to policy definitions mappings
- OPA Server - Policy Decision Point (PDP), makes authorization decision based on provided policies and request context (policy decisions happen)
  - [Rego Policy Document](./rego/policy_decision_document.rego)
- [Petstore service](./fastapi_petstore_service.py) - Multi-tenant service with Policy Enforcement Points (where policy enfocement happens)

![AuthZ POC Architecture](diagrams/DemoAuthZArchitecture.png)

## Running the POC

1. Download latest compatible OPA server <https://www.openpolicyagent.org/docs/latest/#running-opa>

   ```bash
   curl -L -o opa https://openpolicyagent.org/downloads/v0.61.0/opa_darwin_amd64
   chmod 755 ./opa
   ```

1. Create Python virtual environment

    ```bash
    python -m venv .venv && source .venv/bin/activate  # For Windows, use: .venv\Scripts\activate
    python -m pip install --upgrade pip
    ```

1. Install Python dependencies

    ```bash
    pip install -r requirements.txt
    ```

1. **Policy Decision Point (PDP) - OPA Server**: This service does the policy evaluation. It pulls the user's current roles that are used for policy evaluation from the Roles Management Service. Run it with the following command:

    ```bash
    ./opa run -s --log-level debug --log-format text --set decision_logs.console=true
    ```

    Then, load the policy document into the OPA Server:

    ```bash
    curl -X PUT --data-binary @rego/policy_decision_document.rego localhost:8181/v1/policies/td/authorization/policy_decision_document
    ```

1. **Authentication Service**: This service simulates a user authentication and JWT token issuer. Run it with the following command:

    ```bash
    uvicorn fastapi_authentication_service:app --host 127.0.0.1 --port 8003
    ```

1. **Authorization Service**: This service simulates roles to policies mapping and caches current authenticated users to roles mapping. Run it with the following command:

    ```bash
    uvicorn fastapi_authorization_service:app --host 127.0.0.1 --port 8002
    ```

1. **Policy Enforcement Point (PEP) - Multi-Tenant PetStore Service**: This service is integrated with PDP/OPA for authorization decision making. Run it with the following command:

    ```bash
    uvicorn fastapi_petstore_service:app --host 127.0.0.1 --port 8001

1. Interact with the services using the following swagger endpoints

    - Authentication Service: [http://127.0.0.1:8003/docs#](http://127.0.0.1:8003/docs#)
    - Roles Management Service: [http://127.0.0.1:8002/docs#](http://127.0.0.1:8002/docs#)
    - Petstore Service: [http://127.0.0.1:8001/docs#](http://127.0.0.1:8001/docs#)

1. Steps for running the demo

    1. **Generate a JWT token**: Navigate to the Authentication Service at [http://127.0.0.1:8003/docs#](http://127.0.0.1:8003/docs#). Use the POST /api/generate_token API with the following JSON payload:

        ```json
        {
            "tenant": "tenantA",
            "sub": "user123"
        }
        ```

    1. **Copy the JWT token**: From the response, copy the generated JWT token. It should look something like this: `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ0ZW5hbnQiOiJ0ZW5hbnRBIiwic3ViIjoidXNlcjEyMyIsImlhdCI6MTcwNjkwMjMzMH0.718AooRw9Gz6B0VF4UK0Xg3L6s1KDf_7zL6EV4_CMb0`.

    1. **Test the Petstore Service**: Go to the Petstore Service at [http://127.0.0.1:8001/docs#](http://127.0.0.1:8001/docs#). Click the authorize button and paste the JWT token. Then, call the desired APIs. They should all return a success response.

    1. **Check your roles and policies**: Navigate to the Roles Management Service at [http://127.0.0.1:8002/docs#](http://127.0.0.1:8002/docs#). Click the authorize button and paste the JWT token. Call the GET/api/user-roles-policies API to retrieve your current roles and policies. Copy the response body.

    1. **Test different roles and policies**: Modify the roles and/or policies in the copied response body to simulate different scenarios based on the desired policy enforcement.

    1. **Update your roles and policies**: Use the POST /api/user-roles-policies/set-my-roles-policies API with the modified roles/policies in the request body.

    1. **Observe the effects of the changes**: Go back to the Petstore Service at [http://127.0.0.1:8001/docs#](http://127.0.0.1:8001/docs#). Call the desired APIs and observe how the authorization is handled based on the role/policy changes you made.

## Debugging OPA Policies

- [Open Policy Agent Policy Reference Debugging](https://www.openpolicyagent.org/docs/latest/policy-reference/#debugging)
- [Open Policy Agent Envoy Debugging Performance Issues](https://www.openpolicyagent.org/docs/latest/envoy-debugging/#debugging-performance-issues)

### Running Tests

- [Rego Policy Document Unit Tests](./rego/policy_decision_document_test.rego)
- [E2E Petstore Tests](./e2e_tests/e2e_petstore_tests.py)

```bash
# Run Rego Policy Document unit tests
./opa test --explain=full -v rego/policy_decision_document.rego rego/policy_decision_document_test.rego

# Run Petstore E2E tests
pytest e2e_tests/e2e_petstore_tests.py
```

## Dependencies

pip install pyjwt fastapi uvicorn httpx python-jose requests pytest

When updating depdencies, ensure the requirements.txt file is updated `pip freeze > requirements.txt`

## Future Investigations and POCs

- **Integration with BYOIDP Group Mappings:** Implement functionality to map group memberships from customer-provided Identity Providers (in the Bring Your Own IDP model) to existing roles within the customer's VCL tenant. This feature will streamline access control by automatically aligning external group memberships with the appropriate access levels and permissions within the platform, enhancing both usability and security.
- **Enhanced Policy Management:** Develop strategies for more dynamic policy management and version control, allowing for real-time updates.
- **Audit Logging for Policy Decisions:** Implement comprehensive logging mechanisms to capture policy decisions made by the OPA server. This will facilitate better monitoring, troubleshooting, and compliance for auditing.
- **Scalability and Performance Optimization:** Evaluate and optimize the performance of the authorization services, especially under high load, to ensure scalability of the multi-tenant platform.
- **Advanced Role and Policy Modeling:** Explore more complex role and policy models to accommodate a wider range of access control scenarios and business requirements.
- **Integration with External Identity Providers:** Extend the platform's capabilities to seamlessly integrate with external identity providers, enhancing flexibility and user management.
- **Security Enhancements:** Continuously assess and improve the security posture of the platform, including encryption of sensitive data, secure token handling, and protection against common vulnerabilities.
- **User Interface for Role and Policy Administration:** Develop a user-friendly interface for role, policy creation, management, and testing, making it accessible to administrators without deep technical knowledge.
- **Comprehensive Testing Framework:** Establish a comprehensive testing framework for policies, including automated tests for new policy definitions and changes.

## Appendix

Notes:

- Versioning policies in source control provides a comprehensive history of each policy, enabling changes to be tested in isolated branches prior to being merged into the main release branch. This approach facilitates concurrent policy development by multiple contributors. Additionally, it allows for the implementation of necessary approval processes and checks to ensure that all changes undergo thorough vetting and testing before they are incorporated into the main branch.

```bash

# upsert policy in OPA
curl -X PUT --data-binary @rego/policy_decision_document.rego localhost:8181/v1/policies/td/authorization/policy_decision_document
# get policy in OPA
curl -X GET localhost:8181/v1/policies/td/authorization/policy_decision_document | jq

# example call to evaluate a policy in OPA
curl -X POST "http://localhost:8181/v1/data/td/authorization/policy_decision_document/allow?explain=full" \
-H "Content-Type: application/json" \
-d '{
    "input": {
        "jwt": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJ1c2VyMTIzIiwidGVuYW50IjoidGVuYW50QSJ9.m9PMo1kzLQ6k5Yjbb9R2y8h0jceX_eNaxTrkWbZWfJk",
        "tenant_id": "tenantA",
        "service": "petstore",
        "action": "describePet",
        "resource": "pet",
        "extra_data": {"pet:status": "in_store"}
    }
}'
```

## References

- [AWS SaaS Multi-Tenant API Access Authorization](https://docs.aws.amazon.com/prescriptive-guidance/latest/saas-multitenant-api-access-authorization/welcome.html)
- [Stop Overloading JWTs with Permission Claims](https://sdoxsee.github.io/blog/2020/01/06/stop-overloading-jwts-with-permission-claims.html)
- [Hardcoded vs Externalized Authorization](https://www.aserto.com/blog/hardcoded-vs-externalized-authorization)
- [Policy Engines](https://www.permit.io/blog/policy-engines)
- [Open Policy Agent](https://www.openpolicyagent.org/)
- [Open Policy Agent Deep Dive Video](https://www.youtube.com/watch?v=T7ojX4YnmTA)
- [The Challenges of Using OPA for Application Authorization](https://www.aserto.com/blog/the-challenges-of-using-opa-for-application-authorization)
