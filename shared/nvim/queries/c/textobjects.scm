; extends

(conditional_expression
  condition: (_) @conditional.inner) @conditional.outer

(conditional_expression
  consequence: (_) @conditional.inner) @conditional.outer

(conditional_expression
  alternative: (_) @conditional.inner) @conditional.outer
