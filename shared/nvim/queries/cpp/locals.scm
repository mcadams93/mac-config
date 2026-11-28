; extends

; Function definitions inside class definitions
(function_definition
  declarator: [
    (function_declarator [
      (field_identifier)
      (identifier) ] @local.definition.method)
    (_
      (function_declarator
        declarator: (field_identifier) @local.definition.method)) ])

; Operator declarations / definitions
(function_declarator
  declarator: [
    (operator_name) @local.definition.operator
    (qualified_identifier
      name: (operator_name) @local.definition.operator) ])

; Google test case definitions
(function_definition
  (function_declarator
    declarator: (identifier) @_gtest_macro
    parameters: (parameter_list
      (parameter_declaration)
      (parameter_declaration
        type: (type_identifier) @local.definition.test)))
    (#any-of? @_gtest_macro "TEST_F" "TEST_P"))
