@tool
extends RefCounted

const ASSET_ROOT := "res://assets"
const PREFAB_ROOT := "res://assets/Prefabs"
const MAP_ROOT := "res://Maps"
const SHADER_ROOT := "res://shaders"
const RUNTIME_DATA_ROOT := "res://data/runtime"
const RUNTIME_DATA_CATALOG_PATH := "res://data/runtime/production_data_catalog.json"
const RUNTIME_AUTHORING_RECORDS_PATH := "res://data/runtime/authoring_runtime_records.json"

const CONTENT_ROOTS := [
	ASSET_ROOT,
	MAP_ROOT,
	SHADER_ROOT,
]

const SCENE_SOURCE_ROOTS := [
	PREFAB_ROOT,
	MAP_ROOT,
]

const MATERIAL_SCAN_ROOTS := [
	ASSET_ROOT,
	MAP_ROOT,
]

const DESIGNATED_MATERIAL_ROOT := "res://assets/materials/extracted"
