use qtbridge::qobject;

#[derive(Default)]
pub struct AppInfo;

#[qobject(Singleton, ConvertToCamelCase)]
impl AppInfo {
    #[qslot]
    fn version(&self) -> String {
        env!("CARGO_PKG_VERSION").to_owned()
    }
}
