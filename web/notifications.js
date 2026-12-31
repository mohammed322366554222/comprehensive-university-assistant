window.UniNotifications = {
  get permission() {
    if (!('Notification' in window)) return 'unsupported';
    return Notification.permission;
  },
  async requestPermission() {
    if (!('Notification' in window)) return 'unsupported';
    return await Notification.requestPermission();
  },
  async show(title, body) {
    if (!('Notification' in window) || Notification.permission !== 'granted') return;
    const options = {
      body,
      icon: new URL('icons/Icon-192.png', document.baseURI).href,
      tag: 'university-assistant-reminder'
    };
    try {
      // On mobile browsers, notifications should be displayed by the SW.
      if ('serviceWorker' in navigator) {
        const registration = await navigator.serviceWorker.ready;
        await registration.showNotification(title, options);
      } else {
        new Notification(title, options);
      }
    } catch (error) {
      console.warn('Notification could not be shown:', error);
    }
  }
};
