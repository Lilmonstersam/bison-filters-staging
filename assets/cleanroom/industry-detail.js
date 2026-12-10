(function () {
    'use strict';
    var page = document.querySelector('.industry-page');
    if (!page) return;

    var faqItems = page.querySelectorAll('.cr-faq details');
    Array.prototype.forEach.call(faqItems, function (item) {
        var summary = item.querySelector('summary');
        var answer = item.querySelector('p');
        if (!summary || !answer || typeof answer.animate !== 'function') return;

        summary.addEventListener('click', function (event) {
            event.preventDefault();
            if (item.classList.contains('cr-animating')) return;

            var opening = !item.open;
            if (opening) item.open = true;
            else item.classList.add('cr-closing');

            item.classList.add('cr-animating');
            answer.style.overflow = 'hidden';
            var expandedHeight = answer.scrollHeight;
            var expandedFrame = { height: expandedHeight + 'px', opacity: 1, paddingBottom: '28px' };
            var collapsedFrame = { height: '0px', opacity: 0, paddingBottom: '0px' };
            var animation = answer.animate(
                opening ? [collapsedFrame, expandedFrame] : [expandedFrame, collapsedFrame],
                { duration: 300, easing: 'ease-out' }
            );

            animation.onfinish = function () {
                if (!opening) item.open = false;
                item.classList.remove('cr-animating', 'cr-closing');
                answer.style.overflow = '';
            };
        });
    });

    var form = page.querySelector('.cr-form');
    if (!form) return;
    var stateKey = page.getAttribute('data-form-state') || 'bisonIndustryQuote';
    var controls = form.querySelectorAll('[name^="cr_"]:not([name="cr_website"])');
    if (history.state && history.state[stateKey]) {
        var values = history.state[stateKey];
        Array.prototype.forEach.call(controls, function (field) {
            if (values[field.name] === undefined) return;
            if (field.type === 'checkbox') field.checked = values[field.name] === true;
            else field.value = values[field.name];
        });
    }
    var status = form.querySelector('.cr-form-status');
    if (status && status.textContent.trim()) {
        status.setAttribute('tabindex', '-1');
        status.focus();
        if (!form.querySelector('.cr-submit') && history.state) {
            var cleared = Object.assign({}, history.state);
            delete cleared[stateKey];
            history.replaceState(cleared, '');
        }
    }
    form.addEventListener('submit', function (event) {
        if (!form.checkValidity()) { event.preventDefault(); form.reportValidity(); return; }
        var nextState = Object.assign({}, history.state || {});
        nextState[stateKey] = {};
        Array.prototype.forEach.call(controls, function (field) {
            nextState[stateKey][field.name] = field.type === 'checkbox' ? field.checked : field.value;
        });
        history.replaceState(nextState, '');
    });
}());
