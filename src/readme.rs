use qtbridge::qobject;

#[derive(Default)]
pub struct ReadmeEngine;

#[qobject(Singleton, ConvertToCamelCase)]
impl ReadmeEngine {
    #[qslot]
    fn content(&self) -> String {
        include_str!("../README.md").to_owned()
    }
}
