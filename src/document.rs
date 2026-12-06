use serde::{Deserialize, Serialize};

#[derive(Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub(crate) struct AtlasDocument {
    pub version: u32,
    pub ports: Vec<SavedPort>,
    pub nodes: Vec<SavedNode>,
    pub edges: Vec<SavedEdge>,
}

#[derive(Clone, Copy, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub(crate) struct SavedPort {
    pub number: i32,
    pub device: i32,
}

#[derive(Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub(crate) struct SavedNode {
    pub id: i32,
    pub kind: String,
    pub device: Option<usize>,
    pub port: Option<u32>,
    pub x: f64,
    pub y: f64,
    pub value: Option<f64>,
}

#[derive(Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub(crate) struct SavedEdge {
    pub from: i32,
    pub from_port: usize,
    pub to: i32,
    pub to_port: usize,
}
