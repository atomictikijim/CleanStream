enum ControlPageScriptA {
    static let text = #"""

    const slider = document.getElementById('slider');
    const status = document.getElementById('status');
    const battery = document.getElementById('battery');
    const thermal = document.getElementById('thermal');
    const quality = document.getElementById('quality');
    const error = document.getElementById('error');
    const zoomIn = document.getElementById('in');
    const zoomOut = document.getElementById('out');
    const profile = document.getElementById('profile');
    const pauseButton = document.getElementById('pause');
    const focusSlider = document.getElementById('focusSlider');
    const focusStatus = document.getElementById('focusStatus');
    const autoFocus = document.getElementById('autoFocus');
    let state = { zoom: 1, minZoom: 1, maxZoom: 1, batteryLevel: null, batteryState: null, thermal: 'nominal', phase: 'idle', statusText: 'Ready', paused: false, profileID: '', profiles: [], summary: '', stats: '', qualityNote: '', focusMode: 'auto', focusPosition: null, lens: 'wide', lenses: ['wide'] };
    let profileKey = '';

    function formatZoom(value) {
      return value.toFixed(2).replace(/\.?0+$/, '');
    }

    function show(next) {
      state = next;
      document.getElementById('phase').textContent = state.statusText || 'Ready';
      const summary = state.summary || '';
      const stats = state.stats || '';
      document.getElementById('stats').textContent = stats ? (summary ? summary + ' · ' + stats : stats) : (summary || '—');
      if (state.qualityNote) {
        quality.textContent = state.qualityNote;
        quality.className = 'warn';
      } else {
        quality.textContent = '';
        quality.className = '';
      }

      const key = (state.profiles || []).map(function (item) { return item.id + ':' + item.title; }).join('|');
      if (key !== profileKey) {
        profileKey = key;
        profile.innerHTML = '';
        (state.profiles || []).forEach(function (item) {
          const option = document.createElement('option');
          option.value = item.id;
          option.textContent = item.title;
          profile.appendChild(option);
        });
      }
      profile.value = state.profileID;
      const unavailable = state.phase === 'idle' || state.phase === 'stopping';
      profile.disabled = unavailable || !(state.profiles || []).length;
      pauseButton.textContent = state.paused ? 'Resume' : 'Pause';
      pauseButton.disabled = unavailable;
      pauseButton.classList.toggle('active', state.paused);

      slider.min = state.minZoom;
      slider.max = state.maxZoom;
      slider.value = state.zoom;
      status.textContent = 'Zoom ' + formatZoom(state.zoom) + '× · max ' + formatZoom(state.maxZoom) + '×';
      zoomOut.disabled = state.zoom <= state.minZoom + 0.001;
      zoomIn.disabled = state.zoom >= state.maxZoom - 0.001;
      document.querySelectorAll('button[data-factor]').forEach(function (button) {
        button.disabled = Number(button.dataset.factor) > state.maxZoom + 0.001;
      });

      if (state.focusMode === 'locked' && typeof state.focusPosition === 'number') {
        focusSlider.value = state.focusPosition;
        focusStatus.textContent = 'Focus locked at ' + Math.round(state.focusPosition * 100) + '%';
        autoFocus.classList.remove('active');
      } else {
        focusSlider.value = typeof state.focusPosition === 'number' ? state.focusPosition : 0.5;
        focusStatus.textContent = 'Auto focus';
        autoFocus.classList.add('active');
      }
      focusSlider.disabled = unavailable;
      autoFocus.disabled = unavailable;

      document.querySelectorAll('button[data-lens]').forEach(function (button) {
        const available = (state.lenses || []).indexOf(button.dataset.lens) >= 0;
"""#
}
