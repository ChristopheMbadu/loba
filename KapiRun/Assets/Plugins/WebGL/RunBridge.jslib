mergeInto(LibraryManager.library, {
    RunDeck: function() {
        return stringToNewUTF8(window.kapiDeck || "");
    },
    RunEvent: function(ptr) {
        if(window.kapiSend) window.kapiSend(UTF8ToString(ptr));
    }
});
