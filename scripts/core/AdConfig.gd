class_name AdConfig
extends RefCounted

## AdConfig: Central AdMob configuration for Hill Climb V2 (HC-004).
## Separates Google's official Android test IDs from future owner-supplied production IDs.
## Package ID (com.inkyank.wildroute) is separate from the AdMob App ID.

## --- Official Google Android Test Configuration ---
const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_BANNER_ID := "ca-app-pub-3940256099942544/6300978111"
const TEST_ADAPTIVE_BANNER_ID := "ca-app-pub-3940256099942544/9214589741"
const TEST_INTERSTITIAL_ID := "ca-app-pub-3940256099942544/1033173712"
const TEST_REWARDED_ID := "ca-app-pub-3940256099942544/5224354917"

## --- Future Production Configuration (awaiting owner AdMob account; NEVER put fake IDs here) ---
const PRODUCTION_ENABLED := false
const PRODUCTION_APP_ID := ""
const PRODUCTION_BANNER_ID := ""
const PRODUCTION_INTERSTITIAL_ID := ""
const PRODUCTION_REWARDED_ID := ""

## --- Global Interstitial Frequency Policy (shared across Endless, Survival, Indian Roads) ---
const INTERSTITIAL_MIN_SESSIONS := 3
const INTERSTITIAL_MIN_INTERVAL_SEC := 180

## --- Rewards Hub Economy Policy ---
## Based on VehicleRegistry: unlock costs 150-800, upgrades 50/120/250/500.
## 75 coins x 3/day = max 225 coins/day (modest helper without breaking progression).
const HUB_COIN_REWARD := 75
const HUB_DAILY_LIMIT := 3

## --- Approved Static Banner Placements ---
## Garage (ConsoleCard at bottom edge) and Indian Roads State Selection (RouteCardsContainer
## filmstrip at bottom edge) are intentionally excluded so banners never overlap navigation controls.
const ALLOWED_BANNER_PLACEMENTS: Array[String] = [
	"main_menu",
]

static func is_production_configured() -> bool:
	return (
		PRODUCTION_ENABLED
		and not PRODUCTION_APP_ID.is_empty()
		and not PRODUCTION_BANNER_ID.is_empty()
		and not PRODUCTION_INTERSTITIAL_ID.is_empty()
		and not PRODUCTION_REWARDED_ID.is_empty()
	)

## Release builds also show Google's test ads until the real IDs above are filled in and enabled.
static func use_test_ads() -> bool:
	return OS.is_debug_build() or not is_production_configured()

static func are_ads_enabled() -> bool:
	return use_test_ads() or is_production_configured()

static func get_banner_unit_id() -> String:
	if use_test_ads():
		return TEST_ADAPTIVE_BANNER_ID
	return PRODUCTION_BANNER_ID if is_production_configured() else ""

static func get_interstitial_unit_id() -> String:
	if use_test_ads():
		return TEST_INTERSTITIAL_ID
	return PRODUCTION_INTERSTITIAL_ID if is_production_configured() else ""

static func get_rewarded_unit_id() -> String:
	if use_test_ads():
		return TEST_REWARDED_ID
	return PRODUCTION_REWARDED_ID if is_production_configured() else ""
