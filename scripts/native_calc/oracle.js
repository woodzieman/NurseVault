#!/usr/bin/env node
// Run a Merck EBMcalc .htm's ORIGINAL JavaScript under a minimal DOM shim
// and report results. Ground truth for validating transpiled Swift specs.
//
// Usage: node oracle.js <file.htm> '<inputsJson>'
// inputsJson maps form element names to values:
//   "Age": "65"            -> text param raw value
//   "Age_unit": 1          -> select by index (or option label as string)
//   "Cirrhosis_radio": 1   -> radio group index (or "label")
//   "X_chk": true          -> checkbox
// Output: JSON {doCalc, values:{name:value}, rr:{id:html}, alerts:[...]}
'use strict';
const fs = require('fs');
const vm = require('vm');

const [,, htmPath, inputsJson] = process.argv;
const src = fs.readFileSync(htmPath, 'utf8');
const inputs = inputsJson ? JSON.parse(inputsJson) : {};

// ---------- DOM shim ----------
const alerts = [];
const rrWrites = {};   // element id -> last innerHTML/bgColor set
const fieldWrites = {};// form element name -> value written by fx

function makeSelect(name) {
  // populated later from HTML; placeholder
  return baseEl({ tagName: 'SELECT', name, options: [], selectedIndex: 0,
           get value() { const o = this.options[this.selectedIndex]; return o ? o.value : ''; } });
}
function baseEl(extra) {
  return Object.assign({
    focus() {}, blur() {}, click() {}, select() {}, addEventListener() {},
    removeEventListener() {}, setAttribute() {}, getAttribute() { return null; },
    appendChild() {}, removeChild() {}, insertBefore() {},
    style: {}, className: '', disabled: false, readOnly: false,
  }, extra);
}

function makeInput(name) {
  return baseEl({ tagName: 'INPUT', name, value: '', checked: false, type: 'text' });
}
function makeRadioGroup(name) {
  const arr = [];
  arr.checked = false; // collection-level (unused but harmless)
  return Object.assign(arr, { tagName: 'RADIOGROUP', name,
    // HTMLCollection-like: indexing works; setting checked on element sets it
  });
}

const formNames = new Set();
let formObj = null;

const documentShim = {
  getElementById(id) {
    if (!this._els) this._els = {};
    if (!this._els[id]) {
      this._els[id] = baseEl({ id, innerHTML: '', bgColor: '', ariaLabel: '', value: '',
        textContent: '' });
    }
    return this._els[id];
  },
  createElement() { return baseEl({}); },
  createTextNode() { return baseEl({}); },
  getElementsByTagName() { return []; },
  getElementsByName() { return []; },
  querySelector() { return null; },
  querySelectorAll() { return []; },
  addEventListener() {}, removeEventListener() {},
  write() {}, writeln() {},
  get forms() { return { 0: formObj, length: 1 }; },
};

// ---- parse the form + selects + radios out of the HTML ----
const formMatch = src.match(/<form\b[^>]*name="(\w+)"[^>]*>/) || src.match(/<form\b[^>]*id="(\w+)"[^>]*>/);
const formName = formMatch ? formMatch[1] : 'calc_form';
formObj = { name: formName };
documentShim[formName] = formObj;

// selects (with their options)
for (const m of src.matchAll(/<select\b([^>]*)name="(\w+)"[^>]*>([\s\S]*?)<\/select>/g)) {
  const [, attrs, name, body] = m;
  const sel = makeSelect(name);
  for (const om of body.matchAll(/<option\b([^>]*)>([\s\S]*?)<\/option>/g)) {
    const [, oattrs, otext] = om;
    const vm2 = oattrs.match(/value="([^"]*)"/);
    const label = otext.replace(/<[^>]*>/g, '').replace(/&nbsp;/g, ' ').trim();
    sel.options.push({ value: vm2 ? vm2[1] : label, text: label || (vm2 ? vm2[1] : ''),
                       selected: /selected/i.test(oattrs) });
    if (/selected/i.test(oattrs)) sel.selectedIndex = sel.options.length - 1;
  }
  formObj[name] = sel;
}
// textareas (result fields like AndrogenDef's mccriteria)
for (const m of src.matchAll(/<textarea\b[^>]*name="(\w+)"[^>]*>/g)) {
  formObj[m[1]] = makeInput(m[1]);
}
// text/hidden inputs
for (const m of src.matchAll(/<input\b[^>]*name="(\w+)"[^>]*>/g)) {
  const attrs = m[0], name = m[1];
  if (/type="checkbox"/i.test(attrs)) {
    if (Array.isArray(formObj[name])) {
      const cb = makeInput(name); cb.type = 'checkbox';
      formObj[name].push(cb);
    } else if (formObj[name] && formObj[name].type === 'checkbox') {
      formObj[name] = [formObj[name], (() => { const cb = makeInput(name); cb.type = 'checkbox'; return cb; })()];
    } else {
      formObj[name] = makeInput(name), formObj[name].type = 'checkbox';
    }
  } else if (/type="radio"/i.test(attrs)) {
    const gname = name; // radios share group name
    if (!Array.isArray(formObj[gname])) {
      const grp = [];
      grp.tagName = 'RADIOGROUP';
      formObj[gname] = grp;
    }
    const vm3 = attrs.match(/value="([^"]*)"/);
    formObj[gname].push({ tagName: 'INPUT', type: 'radio', name: gname,
      value: vm3 ? vm3[1] : '', checked: /checked/i.test(attrs) });
  } else {
    if (!formObj[name]) formObj[name] = makeInput(name);
  }
}
// checkboxes/radios may appear before their name capture; ensure arrays exist
for (const m of src.matchAll(/name="(\w+_radio)"/g)) {
  if (!formObj[m[1]]) { const grp = []; grp.tagName = 'RADIOGROUP'; formObj[m[1]] = grp; }
}

// ---------- sandbox ----------
const sandbox = {
  document: documentShim,
  alert: (msg) => alerts.push(String(msg)),
  confirm: () => true,
  setTimeout: (fn) => 0,       // never fire timers (resetInTime etc.)
  clearTimeout: () => {},
  setInterval: () => 0,
  clearInterval: () => {},
  navigator: { userAgent: 'oracle' },
  location: { search: '', href: 'file://oracle', reload() {} },
  addEventListener() {}, removeEventListener() {},
  window: null,
  console: { log() {}, warn() {}, error() {} },
  Date: Date,
};
sandbox.window = sandbox;
sandbox.self = sandbox;
sandbox.globalThis = sandbox;
const context = vm.createContext(sandbox);

// run every <script> block (skip src= externals)
let scriptCount = 0;
for (const m of src.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/g)) {
  const attrs = m[1], body = m[2];
  if (/\bsrc\s*=/i.test(attrs)) continue;
  if (!body.trim()) continue;
  try { vm.runInContext(body, context, { filename: 'inline-script' }); scriptCount++; }
  catch (e) { alerts.push('[script-error] ' + e.message); }
}

// ---------- apply inputs ----------
function resolveEl(key) {
  if (formObj[key] !== undefined) return formObj[key];
  // Plain inputs are named `cc1`, not `cc1_param` (REQNUM-style fields).
  if (key.endsWith('_param') && formObj[key.slice(0, -6)] !== undefined) {
    return formObj[key.slice(0, -6)];
  }
  for (const suffix of ['_param', '_unit', '_radio', '_chk', '_select', '']) {
    const cand = formObj[key + suffix];
    if (cand !== undefined) return cand;
  }
  return undefined;
}

function applyInputs() {
  const problems = [];
  for (const [key, val] of Object.entries(inputs)) {
    const el = resolveEl(key);
    if (el === undefined) { problems.push('no form element: ' + key); continue; }
    if (Array.isArray(el) && el[0] && el[0].type === 'checkbox') {
      el.forEach(r => { r.checked = !!val; });
    } else if (Array.isArray(el)) {
      // radio group
      let idx = val;
      if (typeof val === 'string' && !/^\d+$/.test(val)) {
        idx = el.findIndex(r => r.value.split('|')[0].toLowerCase() === val.toLowerCase());
        if (idx < 0) idx = el.findIndex(r => r.value.toLowerCase().includes(val.toLowerCase()));
      }
      idx = Number(idx);
      if (!(idx >= 0 && idx < el.length)) { problems.push('radio index out of range: ' + key); continue; }
      el.forEach((r, i) => { r.checked = (i === idx); });
    } else if (el.tagName === 'SELECT') {
      let idx = val;
      if (typeof val === 'string') {
        const byLabel = el.options.findIndex(o => o.text.toLowerCase() === val.toLowerCase());
        const byValue = el.options.findIndex(o => o.value.toLowerCase() === val.toLowerCase());
        idx = byLabel >= 0 ? byLabel : byValue;
        if (idx < 0) { problems.push('no option "' + val + '" for ' + key); continue; }
      }
      el.selectedIndex = Number(idx);
    } else if (el.type === 'checkbox') {
      el.checked = !!val;
    } else {
      el.value = String(val);
    }
  }
  return problems;
}
const problems = applyInputs();

// ---------- run the calc function(s) ----------
const fxNames = Object.getOwnPropertyNames(context)
  .filter(k => /_fx$/.test(k) && typeof context[k] === 'function');
// prefer the form-name-matching one
let target = fxNames.find(n => n.toLowerCase().startsWith(formName.toLowerCase().slice(0, 6))) || fxNames[0]
  || (typeof context.unitConvert === 'function' ? 'unitConvert' : undefined);
let runError = null;
if (target) {
  try { vm.runInContext(target + '();', context); }
  catch (e) { runError = e.message; }
} else {
  runError = 'no *_fx function found';
}

// ---------- collect results ----------
const values = {};
for (const key of Object.keys(formObj)) {
  const el = formObj[key];
  if (el && el.tagName === 'INPUT' && !Array.isArray(el) && el.type !== 'checkbox' && el.type !== 'radio') {
    if (el.value !== '' && el.value !== undefined) values[key] = el.value;
  }
  if (el && el.type === 'checkbox') values[key] = el.checked;
  if (Array.isArray(el) && el[0] && el[0].type === 'checkbox') values[key] = el.map(e => e.checked);
}
const doCalc = context.doCalc;
const rr = {};
for (const [id, el] of Object.entries(documentShim._els || {})) {
  if (el.innerHTML || el.bgColor) rr[id] = { html: el.innerHTML, bgColor: el.bgColor };
}
// also grab any element whose id starts with rr or equals ttxt/inputchk even if empty-set
console.log(JSON.stringify({
  file: htmPath.split('/').pop(), scripts: scriptCount, fx: target,
  doCalc: doCalc === undefined ? null : doCalc,
  runError, problems, values, rr, alerts,
}, null, 1));
