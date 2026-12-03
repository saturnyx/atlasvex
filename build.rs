fn main() {
    println!("cargo:rerun-if-changed=qml");
    println!("cargo:rerun-if-changed=assets");
    cxx_qt_build::CxxQtBuilder::new()
        .qrc("qml/qml.qrc")
        .build();
}
