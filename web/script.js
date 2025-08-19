console.log('[MultiJob] script.js loaded');

(() => {
  const body = document.body;
  const jobsBox = document.getElementById('jobs-box');
  const jobsList = document.getElementById('jobs-list');
  const infoBox = document.getElementById('info-box');
  const gradeTxt = document.getElementById('grade-txt');
  const salaryTxt = document.getElementById('salary-txt');
  const equipBtn = document.getElementById('equip-btn');
  const deleteBtn = document.getElementById('delete-btn');

  let selected = null;
  let jobs = [];

  const parentRes = () => GetParentResourceName();

  /* ---- UI helpers ---- */
  const closeAll = () => {
    body.classList.remove('show-menu', 'show-info');
    jobsBox.style.display = 'none';
    infoBox.style.display = 'none';
    selected = null;
    fetch(`https://${parentRes()}/nuiClose`, { method: 'POST' });
  };

  const clearSelection = () => {
    selected = null;
    [...jobsList.children].forEach(el => el.classList.remove('selected'));
    infoBox.style.display = 'none';
    body.classList.remove('show-info');
  };

  /* ---- Build job list ---- */
  const buildJobList = () => {
    jobsList.innerHTML = '';
    jobs.forEach(job => {
      const btn = document.createElement('button');
      btn.className = 'jobBtn';
      btn.textContent = job.job_label.toUpperCase();

      btn.addEventListener('click', () => {
        // 1. reset & mark selection
        clearSelection();
        btn.classList.add('selected');
        selected = job;

        // 2. show info box
        infoBox.style.display = 'flex';
        body.classList.add('show-info');
        deleteBtn.style.display = job.isDefault ? 'none' : 'inline-block';

        // 3. update UI immediately
        setTextWithGlitch(gradeTxt, `Grade: ${job.grade_label}`);
        setTextWithGlitch(salaryTxt, `Salary: $${job.salary || 0}`);

        applyGlitchToElement(equipBtn);
        if (!job.isDefault) setTimeout(() => applyGlitchToElement(deleteBtn), 100);
      });


      jobsList.appendChild(btn);
    });
  };

  /* ---- NUI listener ---- */
  window.addEventListener('message', (e) => {
    const d = e.data;
    if (!d || d.action !== 'open') return;

    jobs = d.jobs || [];

    if (d.defaultJob) {
      jobs.push({
        job: d.defaultJob.job,
        job_label: d.defaultJob.job_label || d.defaultJob.job,
        grade_label: d.defaultJob.grade_label || 'Unemployed',
        grade_level: d.defaultJob.grade_level || 0,
        salary: 0,
        isDefault: true
      });
    }

    selected = null;
    infoBox.style.display = 'none';
    jobsBox.style.display = 'flex';

    buildJobList();
    body.classList.add('show-menu');
  });

  /* ---- Buttons ---- */
  equipBtn.addEventListener('click', () => {
    if (!selected) return;
    fetch(`https://${parentRes()}/equipJob`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ job: selected.job })
    });
    closeAll();
  });

  deleteBtn.addEventListener('click', () => {
    if (!selected) return;
    fetch(`https://${parentRes()}/removeJob`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ job: selected.job })
    });
    closeAll();
  });

  /* ---- Glitch helpers ---- */
  function setTextWithGlitch(element, newText) {
    element.classList.remove('glitch-text');
    void element.offsetWidth;
    element.textContent = newText;
    element.classList.add('glitch-text');
    setTimeout(() => element.classList.remove('glitch-text'), 400);
  }

  function applyGlitchToElement(element) {
    element.classList.remove('glitch-text');
    void element.offsetWidth;
    element.classList.add('glitch-text');
    setTimeout(() => element.classList.remove('glitch-text'), 400);
  }

  /* ---- ESC to close ---- */
  document.addEventListener('keyup', (e) => {
    if (e.key === 'Escape') closeAll();
  });
})();
