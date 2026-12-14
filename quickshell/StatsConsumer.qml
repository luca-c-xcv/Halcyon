import QtQuick

QtObject {
    property bool active: false
    property bool registered: false

    function sync() {
        if (active === registered) return;
        registered = active;
        if (active) Stats.subscribe();
        else Stats.unsubscribe();
    }

    onActiveChanged: sync()
    Component.onCompleted: sync()
    Component.onDestruction: if (registered) Stats.unsubscribe()
}
