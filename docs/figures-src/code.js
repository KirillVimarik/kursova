(function () {
  const RULES = {
    sql: [
      [/--[^\n]*/, 'com'],
      [/'(?:[^'\\\n]|\\.)*'/, 'str'],
      [/\b(?:INT|VARCHAR|CHAR|DATETIME|DATE|ENUM|DECIMAL|SMALLINT|TEXT|InnoDB|NEW|OLD)\b/, 'type'],
      [/\b(?:CONCAT)\b/, 'fn'],
      [/\b(?:CREATE|TABLE|PRIMARY|KEY|AUTO_INCREMENT|NOT|NULL|DEFAULT|CONSTRAINT|FOREIGN|REFERENCES|ON|UPDATE|DELETE|CASCADE|RESTRICT|SET|CHECK|INDEX|ENGINE|UNIQUE|OR|REPLACE|VIEW|AS|SELECT|FROM|JOIN|LEFT|WHERE|IN|AND|IS|PROCEDURE|BEGIN|END|DECLARE|INTO|IF|THEN|SIGNAL|SQLSTATE|MESSAGE_TEXT|DROP|EXISTS|DELIMITER|TRIGGER|AFTER|FOR|EACH|ROW|INSERT|VALUES)\b|\$\$/, 'kw'],
      [/\b\d+\b/, 'num'],
    ],
    python: [
      [/"""[\s\S]*?"""|'''[\s\S]*?'''/, 'str'],
      [/#[^\n]*/, 'com'],
      [/(?:\bf)?"(?:[^"\\\n]|\\.)*"|(?:\bf)?'(?:[^'\\\n]|\\.)*'/, 'str'],
      [/@[\w.]+/, 'deco'],
      [/\b(?:def|return|if|else|elif|for|in|import|from|as|with|try|except|finally|raise|class|yield|pass|not|and|or)\b/, 'kw'],
      [/\b(?:None|True|False|bool|str)\b/, 'type'],
      [/\b\d+\b/, 'num'],
      [/\b[A-Za-z_]\w*(?=\()/, 'fn'],
    ],
    js: [
      [/\/\/[^\n]*/, 'com'],
      [/`(?:[^`\\]|\\.)*`/, 'str'],
      [/"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*'/, 'str'],
      [/\b(?:const|let|var|function|async|await|return|if|else|try|catch|for|of|new)\b/, 'kw'],
      [/\b\d+\b/, 'num'],
      [/\b[A-Za-z_$][\w$]*(?=\()/, 'fn'],
    ],
    yaml: [
      [/#[^\n]*/, 'com'],
      [/"(?:[^"\\\n]|\\.)*"/, 'str'],
      [/(?<=^[ \t]*(?:-[ \t]+)?)[A-Za-z_][\w.-]*(?=:(?:[ \t]|$))/, 'key'],
      [/\b\d+s?\b/, 'num'],
    ],
    docker: [
      [/#[^\n]*/, 'com'],
      [/^[ \t]*(?:FROM|ENV|WORKDIR|COPY|RUN|EXPOSE|CMD)\b/, 'kw'],
      [/"(?:[^"\\\n]|\\.)*"/, 'str'],
      [/\b\d+\b/, 'num'],
    ],
  };

  const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

  function highlight(code, rules) {
    if (!rules.length) return esc(code);
    const re = new RegExp(rules.map(r => '(' + r[0].source + ')').join('|'), 'gm');
    let out = '', last = 0, m;
    while ((m = re.exec(code))) {
      if (m[0] === '') { re.lastIndex++; continue; }
      out += esc(code.slice(last, m.index));
      const cls = rules[m.slice(1).findIndex(g => g !== undefined)][1];
      out += m[0].split('\n').map(p => `<span class="${cls}">${esc(p)}</span>`).join('\n');
      last = re.lastIndex;
    }
    return out + esc(code.slice(last));
  }

  document.querySelectorAll('pre.code').forEach(pre => {
    const start = +pre.dataset.start;
    const html = highlight(pre.textContent.replace(/\s+$/, ''), RULES[pre.dataset.lang] || []);
    pre.innerHTML = html.split('\n').map((l, i) =>
      `<div class="ln"><span class="no">${start + i}</span><span class="tx">${l || ' '}</span></div>`).join('');
  });
})();
