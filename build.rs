fn main() {
    println!("cargo:rerun-if-changed=qml");
    cxx_qt_build::CxxQtBuilder::new()
        .qrc("qml/qml.qrc")
        .build();
}
