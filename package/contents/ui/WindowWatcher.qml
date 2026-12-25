import QtQuick
import org.kde.taskmanager as TaskManager

// Reports `busy` when windows cover the desktop on this screen.
// mode 1: any open (non-minimised) window, mode 2: only maximised / fullscreen ones
Item {
    id: w
    property int mode: 1
    property rect screenGeometry
    property bool busy: false

    TaskManager.VirtualDesktopInfo { id: vdi }
    TaskManager.ActivityInfo { id: ai }

    TaskManager.TasksModel {
        id: tasks
        sortMode: TaskManager.TasksModel.SortDisabled
        groupMode: TaskManager.TasksModel.GroupDisabled
        virtualDesktop: vdi.currentDesktop
        activity: ai.currentActivity
        screenGeometry: w.screenGeometry
        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: w.screenGeometry.width > 0
    }

    function check() {
        let b = false
        for (let i = 0; i < tasks.count; ++i) {
            const idx = tasks.index(i, 0)
            if (!tasks.data(idx, TaskManager.AbstractTasksModel.IsWindow)) continue
            if (tasks.data(idx, TaskManager.AbstractTasksModel.IsMinimized)) continue
            if (mode === 2
                && !tasks.data(idx, TaskManager.AbstractTasksModel.IsMaximized)
                && !tasks.data(idx, TaskManager.AbstractTasksModel.IsFullScreen)) continue
            b = true
            break
        }
        busy = b
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: w.check()
    }
}
