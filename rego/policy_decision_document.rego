# Declare the package for this policy document
package td.authorization.policy_decision_document

# Import the jwt from the input
import input.jwt

# Set the default value for the 'allow' rule to false
default allow = false

# Main authorization logic
# The 'allow' rule is true if the JWT is valid, the claims are not undefined,
# the tenant ID in the claims matches the provided tenant ID, and the result of
# evaluating all policies is "allow"
allow {
	# Verify the JWT and extract the claims
	claims := verify_and_extract_claims(input.jwt)

	# Check if the claims are defined
	claims_are_define(claims)

	# Verify the tenant ID in the claims
	verify_tenant_id(claims, input.tenant_id)

	# Fetch the RBAC data using the JWT
	rbac_data := fetch_rbac_data(input.jwt)

	# Check if the rbac_data is defined
	rbac_data_is_define(rbac_data)

	# Evaluate all policies using the RBAC data, claims, and input parameters
	result := evaluate_all_policies(rbac_data, claims, input.service, input.action, input.resource, input.extra_data)

	# Check if the result of evaluating all policies is "allow"
	result == "allow"
}



# Function to verify JWT and extract claims
# If the JWT is valid, it returns the payload as claims
# If the JWT is not valid, it returns an empty object as claims
verify_and_extract_claims(jwt) = claims {
	# Define the secret key for JWT verification - this is for example purposes, you should not keep secrets in policy document
	secret := "top_secret"

	# Verify the JWT using the HS256 algorithm
	io.jwt.verify_hs256(jwt, secret)

	# Decode the JWT into header, payload, and signature
	[header, payload, signature] := io.jwt.decode(jwt)

	# Set the claims to the payload of the JWT
	claims := payload
} else = claims {
	# If the JWT is not valid, set the claims to an empty object
	claims := {}
}

# Function to check if the claims are defined
claims_are_define(claims) {
	claims != {}
}

# Function to check if the RBAC roles are defined
rbac_data_is_define(rbac_data) {
	rbac_data != {}
}

# Function to verify the tenant ID in the claims
# Returns true if the tenant ID in the claims matches the provided tenant ID
verify_tenant_id(claims, tenant_id) {
	claims.tenant == tenant_id
}

# Function to fetch RBAC data using http.send
# It sends a GET request to the specified URL with the JWT token in the Authorization header
# The RBAC data is extracted from the response using the get_rbac_data_from_response function
fetch_rbac_data(jwt_token) = rbac_data {
	response := http.send({
		"method": "get",
		"url": "http://127.0.0.1:8002/api/user-roles-policies",
		"headers": {"Authorization": jwt_token},
	})
	rbac_data := get_rbac_data_from_response(response)
}

# Function to evaluate all policies and return "deny" if any policy evaluates to "deny"
evaluate_all_policies(rbac_data, claims, service, action, resource, extra_data) = "deny" {
	# Create a set of all policies that evaluate to "deny"
	deny := {role: policy | role := rbac_data.roles[_]; policy := role.policies[_]; evaluate_policy(policy, claims, service, action, resource, extra_data) == "deny"}

	# If there is at least one policy that evaluates to "deny", return "deny"
	count(deny) > 0
}

# Function to evaluate all policies and return "allow" if all policies evaluate to "allow"
evaluate_all_policies(rbac_data, claims, service, action, resource, extra_data) = "allow" {
	# Create a set of all policies that evaluate to "deny"
	deny := {role: policy | role := rbac_data.roles[_]; policy := role.policies[_]; evaluate_policy(policy, claims, service, action, resource, extra_data) == "deny"}

	# Create a set of all policies that evaluate to "allow"
	allow := {role: policy | role := rbac_data.roles[_]; policy := role.policies[_]; evaluate_policy(policy, claims, service, action, resource, extra_data) == "allow"}

	# If there are no policies that evaluate to "deny" and at least one policy that evaluates to "allow", return "allow"
	count(deny) == 0
	count(allow) > 0
}

# Function to evaluate all policies and return "deny" if there are no policies that evaluate to "allow" or "deny"
evaluate_all_policies(rbac_data, claims, service, action, resource, extra_data) = "deny" {
	# Create a set of all policies that evaluate to "deny"
	deny := {role: policy | role := rbac_data.roles[_]; policy := role.policies[_]; evaluate_policy(policy, claims, service, action, resource, extra_data) == "deny"}

	# Create a set of all policies that evaluate to "allow"
	allow := {role: policy | role := rbac_data.roles[_]; policy := role.policies[_]; evaluate_policy(policy, claims, service, action, resource, extra_data) == "allow"}

	# If there are no policies that evaluate to "deny" or "allow", return "deny"
	count(deny) == 0
	count(allow) == 0
}

# Function to evaluate a policy and return "deny" if the policy effect is "deny" and the policy is allowed
evaluate_policy(policy, claims, service, action, resource, extra_data) = "deny" {
	policy.effect == "deny"
	policy_allowed(policy, service, action, resource, extra_data, claims)
}

# Function to evaluate a policy and return "allow" if the policy effect is "allow" and the policy is allowed
evaluate_policy(policy, claims, service, action, resource, extra_data) = "allow" {
	policy.effect == "allow"
	policy_allowed(policy, service, action, resource, extra_data, claims)
}

# Function to evaluate a policy and return "deny" if the policy effect is neither "allow" nor "deny"
evaluate_policy(policy, claims, service, action, resource, extra_data) = "deny" {
	not policy.effect == "allow"
	not policy.effect == "deny"
}

# Function to check if a policy allows an action, resource and conditions.
# Verifies action, resource, and conditions using respective functions.
# If all checks pass, the policy is considered to allow the action and resource.
policy_allowed(policy, service, action, resource, extra_data, claims) {
	action_allowed(policy, action, service)
	resource_allowed(policy, resource)
	meet_conditions(claims, resource, policy.conditions, extra_data)
}

# Function to get RBAC data from the response
# If the status code is 200, the body of the response is returned as the RBAC data
# If the status code is not 200, an error object is returned with the status code and the body of the response
get_rbac_data_from_response(response) = rbac_data {
	response.status_code == 200
	rbac_data := response.body
} else = rbac_data {
	# Handle error case
	rbac_data := {
		"error": "Failed to fetch RBAC data",
		"status_code": response.status_code,
		"error_message": response.body,
	}
}

# Function to check if an action is allowed by the policy
# It checks if the action is in the policy's actions
# If the action is not found, it checks if a wildcard action for the service is in the policy's actions
# If the wildcard action is not found, it checks if a global wildcard is in the policy's actions and that no specific service exists
# If none of these conditions are met, it returns false
action_allowed(policy, action, service) {
	full_action := concat(":", [service, action])
	policy.actions[_] == full_action
} else {
	wildcard_service_action := concat(":", [service, "*"])
	policy.actions[_] == wildcard_service_action
} else {
	global_wildcard := "*"
	policy.actions[_] == global_wildcard
	not specific_service_exists(policy, service)
} else {
	false
}

# Function to check if a specific service exists in the policy's actions
# It returns true if there is an action in the policy's actions that starts with the service
specific_service_exists(policy, service) {
	some i
	startswith(policy.actions[i], concat(":", [service]))
}

# Function to check if a resource is allowed by the policy
# It checks for an exact match, a prefix match with a wildcard, or a global wildcard
# If none of these conditions are met, it returns false
resource_allowed(policy, resource) {
	resource == policy.resources[_] # Exact match
} else {
	some i
	policy_resource := policy.resources[i]
	endswith(policy_resource, "*") # Check for wildcard
	prefix := trim(policy_resource, "*")
	startswith(resource, prefix) # Prefix match
} else {
	policy.resources[_] == "*" # Global wildcard
} else {
	false # Resource not allowed
}

# Function to evaluate conditions for accessing the resource
# If no conditions are specified, it passes by default
# If the condition type is "StringEquals", it checks if the value in extra_data or claims matches the condition value
meet_conditions(claims, resource, conditions, extra_data) {
	conditions == null # No conditions specified
} else {
	conditions.type == "StringEquals"
	extra_data[conditions.key] == conditions.value
} else {
	conditions.type == "StringEquals"
	claims[conditions.key] == conditions.value
}
