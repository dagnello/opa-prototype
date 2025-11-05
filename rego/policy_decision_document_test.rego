package td.authorization.policy_decision_document

test_verify_tenant_id_matches {
	claims := {"tenant": "tenant123"}
	tenant_id := "tenant123"
	verify_tenant_id(claims, tenant_id)
}

test_verify_tenant_id_does_not_match {
	claims := {"tenant": "tenant123"}
	tenant_id := "tenant456"
	not verify_tenant_id(claims, tenant_id)
}

test_verify_tenant_id_missing_in_claims {
	claims := {"other_claim": "value"}
	tenant_id := "tenant123"
	not verify_tenant_id(claims, tenant_id)
}

test_verify_tenant_id_missing_in_input {
	claims := {"tenant": "tenant123"}
	tenant_id := ""
	not verify_tenant_id(claims, tenant_id)
}

test_action_allowed_specific_match {
	policy := {"actions": ["serviceA:read"]}
	action := "read"
	service := "serviceA"
	action_allowed(policy, action, service)
}

test_action_allowed_specific_match {
	policy := {"actions": ["serviceA:read", "serviceB:write", "serviceC:update"]}
	action := "write"
	service := "serviceB"
	action_allowed(policy, action, service)
}

test_action_allowed_service_wildcard_match {
	policy := {"actions": ["serviceA:*", "serviceB:write", "serviceC:update"]}
	action := "list"
	service := "serviceA"
	action_allowed(policy, action, service)
}

test_action_allowed_wildcard_match {
	policy := {"actions": ["*"]}
	action := "read"
	service := "serviceA"
	action_allowed(policy, action, service)
}

test_action_allowed_no_match {
	policy := {"actions": ["serviceA:read", "serviceB:*"]}
	action := "write"
	service := "serviceA"
	not action_allowed(policy, action, service)
}

test_action_allowed_no_service_match {
	policy := {"actions": ["serviceA:read", "serviceB:*"]}
	action := "read"
	service := "serviceC"
	not action_allowed(policy, action, service)
}

test_action_allowed_empty_actions {
	policy := {"actions": []}
	action := "read"
	service := "serviceA"
	not action_allowed(policy, action, service)
}

test_resource_allowed_exact_match {
	policy := {"resources": ["entity:123"]}
	resource := "entity:123"
	resource_allowed(policy, resource)
}

test_resource_allowed_prefix_match {
	policy := {"resources": ["entity:*"]}
	resource := "entity:456"
	resource_allowed(policy, resource)
}

test_resource_allowed_global_wildcard {
	policy := {"resources": ["*"]}
	resource := "any:resource"
	resource_allowed(policy, resource)
}

test_resource_allowed_no_match_exact {
	policy := {"resources": ["entity:789"]}
	resource := "entity:456"
	not resource_allowed(policy, resource)
}

test_resource_allowed_no_match_wildcard {
	policy := {"resources": ["entity:*"]}
	resource := "another:123"
	not resource_allowed(policy, resource)
}

test_meet_conditions_no_conditions {
	meet_conditions({}, {}, null, {})
}

test_meet_conditions_stringequals_extra_data {
	extra_data := {"key1": "value1"}
	conditions := {"type": "StringEquals", "key": "key1", "value": "value1"}
	meet_conditions({}, {}, conditions, extra_data)
}

test_meet_conditions_stringequals_extra_data_not_match {
	extra_data := {"key1": "value2"}
	conditions := {"type": "StringEquals", "key": "key1", "value": "value1"}
	not meet_conditions({}, {}, conditions, extra_data)
}

test_meet_conditions_stringequals_claims {
	claims := {"key1": "value1"}
	conditions := {"type": "StringEquals", "key": "key1", "value": "value1"}
	meet_conditions(claims, {}, conditions, {})
}

test_meet_conditions_stringequals_claims_not_match {
	claims := {"key1": "value2"}
	conditions := {"type": "StringEquals", "key": "key1", "value": "value1"}
	not meet_conditions(claims, {}, conditions, {})
}

test_policy_allowed_all_conditions_met {
	policy := {"actions": ["serviceA:read"], "resources": ["doc123"], "conditions": {"type": "StringEquals", "key": "principle", "value": "user1"}}
	service := "serviceA"
	action := "read"
	resource := "doc123"
	extra_data := {"principle": "user1"}
	claims := {"principle": "user1"}
	policy_allowed(policy, service, action, resource, extra_data, claims)
}

test_policy_not_allowed_action_not_allowed {
	policy := {"actions": ["serviceA:write"], "resources": ["doc123"], "conditions": {"type": "StringEquals", "key": "principle", "value": "user1"}}
	service := "serviceA"
	action := "read"
	resource := "doc123"
	extra_data := {"principle": "user1"}
	claims := {"principle": "user1"}
	not policy_allowed(policy, service, action, resource, extra_data, claims)
}

test_policy_not_allowed_resource_not_allowed {
	policy := {"actions": ["serviceA:read"], "resources": ["doc456"], "conditions": {"type": "StringEquals", "key": "principle", "value": "user1"}}
	service := "serviceA"
	action := "read"
	resource := "doc123"
	extra_data := {"principle": "user1"}
	claims := {"principle": "user1"}
	not policy_allowed(policy, service, action, resource, extra_data, claims)
}

test_policy_not_allowed_condition_not_met {
	policy := {"actions": ["serviceA:read"], "resources": ["doc123"], "conditions": {"type": "StringEquals", "key": "principle", "value": "user2"}}
	service := "serviceA"
	action := "read"
	resource := "doc123"
	extra_data := {"principle": "user1"}
	claims := {"principle": "user1"}
	not policy_allowed(policy, service, action, resource, extra_data, claims)
}

test_evaluate_all_policies_default_deny_no_policies_match {
	rbac_data := {}
	claims := {}
	service := "serviceA"
	action := "read"
	resource := "document"
	extra_data := {}

	result := evaluate_all_policies(rbac_data, claims, service, action, resource, extra_data)
	result == "deny"
}

test_evaluate_all_policies_deny_when_deny_true {
	rbac_data := {"roles": {"role1": {"policies": [{"effect": "deny", "actions": ["serviceA:read"], "resources": ["document"], "conditions": null}]}}}
	claims := {"sub": "user123"}
	service := "serviceA"
	action := "read"
	resource := "document"
	extra_data := {}

	result := evaluate_all_policies(rbac_data, claims, service, action, resource, extra_data)
	result == "deny"
}

test_evaluate_policy_deny {
	policy := {"effect": "deny", "actions": ["service1:action1"], "resources": ["resource1"], "conditions": {"type": "StringEquals", "key": "key1", "value": "value1"}}
	service := "service1"
	action := "action1"
	resource := "resource1"
	extra_data := {"key1": "value1"}
	claims := {}

	result := evaluate_policy(policy, claims, service, action, resource, extra_data)
	result == "deny"
}

test_evaluate_policy_allow {
	policy := {"effect": "allow", "actions": ["service1:action1"], "resources": ["resource1"], "conditions": null}
	service := "service1"
	action := "action1"
	resource := "resource1"
	extra_data := {}
	claims := {}

	result := evaluate_policy(policy, claims, service, action, resource, extra_data)
	result == "allow"
}

test_evaluate_policy_neither {
	policy := {"effect": "other", "actions": ["service1:action1"], "resources": ["resource1"], "conditions": null}
	service := "service1"
	action := "action1"
	resource := "resource1"
	extra_data := {}
	claims := {}

	result := evaluate_policy(policy, claims, service, action, resource, extra_data)
	result == "deny"
}

test_evaluate_all_policies_allow {
	rbac_data := {"roles": {"petstore_manager": {"policies": [
		{"effect": "allow", "actions": ["petstore:listPets", "petstore:describePet"], "resources": ["pet"], "conditions": {"type": "StringEquals", "key": "pet:status", "value": "in_store"}},
		{"effect": "deny", "actions": ["updatePet"], "resources": ["pet"], "conditions": {"type": "StringEquals", "key": "sub", "value": "user123"}},
	]}}}
	claims := {"sub": "user123"}
	service := "petstore"
	action := "describePet"
	resource := "pet"
	extra_data := {"pet:status": "in_store"}
	result := evaluate_all_policies(rbac_data, claims, service, action, resource, extra_data)
	result == "allow"
}

test_evaluate_all_policies_allow_when_allow_true_deny_false {
	rbac_data := {"roles": {"role1": {"policies": [{"effect": "allow", "actions": ["serviceA:read"], "resources": ["document"], "conditions": null}]}}}
	claims := {"sub": "user123"}
	service := "serviceA"
	action := "read"
	resource := "document"
	extra_data := {}
	result := evaluate_all_policies(rbac_data, claims, service, action, resource, extra_data)
	result == "allow"
}

test_evaluate_all_policies_deny {
	rbac_data := {"roles": [{"policies": [{"effect": "deny", "actions": ["service1:action1"], "resources": ["resource1"], "conditions": null}]}]}
	claims := {"sub": "user1"}
	service := "service1"
	action := "action1"
	resource := "resource1"
	extra_data := {}
	result := evaluate_all_policies(rbac_data, claims, service, action, resource, extra_data)
	result == "deny"
}

test_evaluate_all_policies_allow {
	rbac_data := {"roles": [{"policies": [{"effect": "allow", "actions": ["service1:action1"], "resources": ["resource1"], "conditions": {"type": "StringEquals", "key": "key1", "value": "value1"}}]}]}
	claims := {"sub": "user1"}
	service := "service1"
	action := "action1"
	resource := "resource1"
	extra_data := {"key1": "value1"}
	result := evaluate_all_policies(rbac_data, claims, service, action, resource, extra_data)
	result == "allow"
}

test_evaluate_all_policies_neither {
	rbac_data := {"roles": [{"policies": [{"effect": "other", "actions": ["service1:action1"], "resources": ["resource1"], "conditions": null}]}]}
	claims := {"sub": "user1"}
	service := "service1"
	action := "action1"
	resource := "resource1"
	extra_data := {}
	result := evaluate_all_policies(rbac_data, claims, service, action, resource, extra_data)
	result == "deny"
}
