--!strict
-- One lens per resource; plugin.toml decides which command lines each claims.
local lens = require("./lib/lens")

lens.define("history", { table = require("./lib/tables/history"), kv = require("./lib/docs/history") })
lens.define("instance-templates", {
	table = require("./lib/tables/instance_templates"),
	kv = require("./lib/docs/instance_templates"),
})
lens.define("instance-checkpoints", {
	table = require("./lib/tables/instance_checkpoints"),
	kv = require("./lib/docs/instance_checkpoints"),
})
lens.define("volume-templates", {
	table = require("./lib/tables/volume_templates"),
	kv = require("./lib/docs/volume_templates"),
})
lens.define("instances", { table = require("./lib/tables/instances"), kv = require("./lib/docs/instances") })
lens.define("volumes", { table = require("./lib/tables/volumes"), kv = require("./lib/docs/volumes") })
lens.define("services", { table = require("./lib/tables/services"), kv = require("./lib/docs/services") })
lens.define("certificates", {
	table = require("./lib/tables/certificates"),
	kv = require("./lib/docs/certificates"),
})
lens.define("images", { table = require("./lib/tables/images"), kv = require("./lib/docs/images") })
lens.define("metros", { table = require("./lib/tables/metros"), kv = require("./lib/docs/metros") })
lens.define("profiles", { table = require("./lib/tables/profiles"), kv = require("./lib/docs/profiles") })
lens.define("builders", { table = require("./lib/tables/builders"), kv = require("./lib/docs/builders") })
