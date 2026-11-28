-- Default setup (no overlay overrides).
-- When a work/mac overlay provides its own plugins/java_test.lua,
-- it shadows this file and calls require('java_test').setup(opts) with
-- platform-specific configuration.
return require('java_test').setup()
