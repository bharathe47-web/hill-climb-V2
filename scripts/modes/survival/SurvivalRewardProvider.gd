class_name SurvivalRewardProvider
extends RefCounted

## SurvivalRewardProvider: Decoupled rewarded-ad bridge for Survival Extra Life (HC-004).
## Production path ALWAYS delegates to the shared /root/AdMobService autoload and only
## grants an extra life after a genuine earned-reward callback.
## Mock success is disabled in production builds.

var allow_test_mock: bool = false
var mock_should_succeed: bool = false
var mock_delay_seconds: float = 0.0

## Requests a rewarded ad for `reward_type`. Invokes `callback` with Dictionary:
## {"success": bool, "reward_type": String, "claim_id": String, "reason": String}.
func request_reward(reward_type: String, callback: Callable, claim_id: String = "") -> void:
	if not callback.is_valid():
		push_error("SurvivalRewardProvider: Provided callback is invalid!")
		return

	# Strictly isolated test-only mock (never allowed in release/production builds).
	if allow_test_mock and (OS.is_debug_build() or DisplayServer.get_name() == "headless"):
		if mock_delay_seconds > 0.0:
			var tree := Engine.get_main_loop() as SceneTree
			if is_instance_valid(tree):
				await tree.create_timer(mock_delay_seconds).timeout
		callback.call({
			"success": mock_should_succeed,
			"reward_type": reward_type,
			"claim_id": claim_id,
			"reason": "test_mock" if mock_should_succeed else "test_mock_declined",
		})
		return

	var tree := Engine.get_main_loop() as SceneTree
	var ad_svc := tree.root.get_node_or_null("AdMobService") if (tree != null and tree.root != null) else null
	if ad_svc == null or not ad_svc.has_method("request_rewarded_ad"):
		callback.call({
			"success": false,
			"reward_type": reward_type,
			"claim_id": claim_id,
			"reason": "service_unavailable",
		})
		return

	var resolved_claim_id := claim_id
	if resolved_claim_id.is_empty():
		resolved_claim_id = "survival_%d_%d:%s" % [int(Time.get_unix_time_from_system()), randi(), reward_type]
	ad_svc.request_rewarded_ad(resolved_claim_id, reward_type, callback)
