// Run against a served release build. Requires Playwright and Chromium.
const assert = require('node:assert/strict');
const { chromium } = require('playwright');
const base = process.env.HERO_GALLERY_URL || 'http://127.0.0.1:8765/heroui-flutter/';

(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.CHROME_EXECUTABLE || undefined,
    args: ['--no-sandbox', '--enable-webgl', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'],
  });
  try {
    for (const touch of [false, true]) {
      const viewport = touch ? { width: 390, height: 844 } : { width: 1280, height: 900 };
      const page = await browser.newPage({ viewport, hasTouch: touch, colorScheme: 'light' });
      page.setDefaultTimeout(7000);
      const errors = [];
      page.on('pageerror', (error) => errors.push(error.message));
      const use = (locator) => touch ? locator.tap() : locator.click();
      const accessible = (name) => page.getByRole('button', { name, exact: true });
      const visible = (text) => page.getByText(text, { exact: true }).first();
      const enter = async (input, label, value) => {
        await use(input);
        await page.waitForFunction((expected) => {
          let focus = document.activeElement;
          while (focus?.shadowRoot?.activeElement) focus = focus.shadowRoot.activeElement;
          // Flutter can focus the semantics input before attaching its editor.
          // The gallery's fields enable autocorrect when the editor attaches.
          return focus?.matches('input, textarea, [contenteditable=true]') &&
            focus.getAttribute('aria-label')?.startsWith(expected) &&
            focus.getAttribute('autocorrect') === 'on';
        }, label);
        if (touch) await page.keyboard.insertText(value);
        else await page.keyboard.type(value);
        await page.waitForFunction((expected) => {
          let focus = document.activeElement;
          while (focus?.shadowRoot?.activeElement) focus = focus.shadowRoot.activeElement;
          return focus?.value === expected || focus?.textContent === expected;
        }, value);
      };
      await page.goto(base);
      await use(accessible('Profile form'));
      const back = accessible('Back to catalog');
      const save = accessible('Save profile');
      await save.waitFor();
      if (touch) { await back.waitFor(); }
      else { assert.equal(await back.count(), 0, 'wide catalog remains visible'); }
      await use(save);
      await visible('Enter your name.').waitFor();
      await visible('Choose a role.').waitFor();
      const fields = page.getByRole('textbox');
      await enter(fields.nth(0), 'Name *', 'Alex Rivera');
      await enter(fields.nth(1), 'Email *', 'alex@example.com');
      const trigger = page.getByRole('button', { name: /Role.*Select an option|Select an option/ }).first();
      const close = accessible('Close options');
      if (touch) {
        await use(trigger);
        await close.waitFor();
        await use(visible('Engineer'));
      } else {
        // Flutter Web's actionable semantics nodes take part in browser Tab
        // order, which can restart at the catalog after editing a text field.
        let reached = false;
        for (let step = 0; step < 20; step++) {
          await page.keyboard.press('Tab');
          reached = await trigger.evaluate((element) => document.activeElement === element);
          if (reached) break;
        }
        assert.equal(reached, true, 'Select is reachable by Tab');
        await page.keyboard.press('Enter');
        await visible('Engineer').waitFor();
        assert.equal(await close.count(), 0, 'desktop uses anchored menu');
        await page.keyboard.press('Escape');
        await visible('Engineer').waitFor({ state: 'hidden' });
        await page.keyboard.press('Enter');
        await visible('Engineer').waitFor();
        await page.keyboard.press('ArrowDown');
        await page.keyboard.press('Enter');
      }
      await use(save);
      await visible("Profile saved for Alex Rivera · Engineer").waitFor();
      await use(accessible('Appearance'));
      await use(page.getByRole('menuitem', { name: 'Dark', exact: true }));
      await visible("Profile saved for Alex Rivera · Engineer").waitFor();
      if (touch) {
        await use(back);
        await visible('Profile form').waitFor();
      }
      assert.deepEqual(errors, []);
      await page.close();
      console.log(`PASS Chromium ${viewport.width}×${viewport.height} ${touch ? 'touch sheet' : 'keyboard popover and focus return'}`);
    }
  } finally {
    await browser.close();
  }
})().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
