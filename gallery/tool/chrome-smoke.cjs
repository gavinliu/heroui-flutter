// Run against a served release build. Requires Playwright and Chromium.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');
const preview = process.env.HERO_GALLERY_URL || 'http://127.0.0.1:8765/heroui-flutter/';
const classic = new URL(preview);
classic.searchParams.set('gallery', 'classic');
const base = classic.href;

(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.CHROME_EXECUTABLE || undefined,
    args: ['--no-sandbox', '--enable-webgl', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'],
  });
  try {
    console.log('Chromium ' + browser.version());
    const screenshots = process.env.HERO_SCREENSHOTS;
    if (screenshots) fs.mkdirSync(screenshots, { recursive: true });
    for (const touch of [false, true]) {
      const viewport = touch ? { width: 390, height: 844 } : { width: 1280, height: 900 };
      const page = await browser.newPage({ viewport, hasTouch: touch, colorScheme: 'light' });
      page.setDefaultTimeout(7000);
      const errors = [];
      page.on('pageerror', (error) => errors.push(error.message));
      const use = (locator) => touch ? locator.tap() : locator.click();
      const accessible = (name) => page.getByRole('button', { name, exact: true });
      const visible = (text) => page.getByText(text, { exact: true }).first();
      const tabTo = async (locator, label) => {
        for (let step = 0; step < 70; step++) {
          await page.keyboard.press('Tab');
          // Flutter updates focus and the browser accessibility tree on a frame.
          await page.evaluate(() => new Promise(requestAnimationFrame));
          if (await locator.evaluate((element) => document.activeElement === element)) return;
        }
        assert.fail(`${label} is reachable by Tab`);
      };
      const capture = async (name) => {
        if (screenshots) await page.screenshot({ path: path.join(screenshots, viewport.width + '-' + name + '.png') });
      };
      const afterFeedbackFrame = () => page.evaluate(() => new Promise((resolve) => {
        // Wait out the style/ink animation on the Flutter canvas, not just the
        // semantics update. The loading spinner outside the clip never settles.
        const deadline = performance.now() + 300;
        const frame = (time) => {
          if (time < deadline) requestAnimationFrame(frame);
          else resolve();
        };
        requestAnimationFrame(frame);
      }));
      const openAppearance = async (mode) => {
        await use(accessible('Appearance'));
        await use(page.getByRole('menuitem', { name: mode, exact: true }));
      };
      const enter = async (label, value) => {
        // Supporting text can make Flutter expose the field as a named group
        // around the textbox instead of naming the textbox itself.
        const input = page.getByRole('group', { name: label, exact: true })
          .getByRole('textbox')
          .or(page.getByRole('textbox', {
            name: label === 'Name *' ? /^Name \*/ : /^Email \*/,
          }));
        await input.waitFor();
        await use(input);
        await page.waitForFunction(() => {
          let focus = document.activeElement;
          while (focus?.shadowRoot?.activeElement) focus = focus.shadowRoot.activeElement;
          // Flutter can focus the semantics input before attaching its editor.
          // The gallery's fields enable autocorrect when the editor attaches.
          return focus?.matches('input, textarea, [contenteditable=true]') &&
            focus.getAttribute('autocorrect') === 'on';
        });
        if (touch) await page.keyboard.insertText(value);
        else await page.keyboard.type(value);
        await page.waitForFunction((expected) => {
          let focus = document.activeElement;
          while (focus?.shadowRoot?.activeElement) focus = focus.shadowRoot.activeElement;
          return focus?.value === expected || focus?.textContent === expected;
        }, value);
      };
      await page.goto(preview);
      const app = page.frameLocator('#gallery');
      const card = (name) => app.getByRole('button', { name });
      const control = (name) => app.getByRole('button', { name, exact: true });
      const checkViewport = async (width, height, safeTop) => {
        const size = await app.locator('flutter-view').evaluate((view) =>
          [view.clientWidth, view.clientHeight]);
        assert.deepEqual(size, [width, height], 'Flutter fills the device screen');
        const top = await control('Open settings').evaluate((button) =>
          button.getBoundingClientRect().top);
        assert.ok(top >= safeTop && top < safeTop + 10, 'toolbar clears the status area');
      };
      const components = card(/Explore all components/);
      await components.waitFor();
      await card(/Try different themes/).waitFor();
      await card(/View components in action/).waitFor();
      await checkViewport(402, 874, 59);
      await capture('home');
      const phoneWidth = (await components.boundingBox()).width;
      await use(accessible('iPad'));
      await afterFeedbackFrame();
      await checkViewport(820, 1180, 28);
      const bottom = await card(/View components in action/).evaluate((button) =>
        button.getBoundingClientRect().bottom);
      assert.ok(Math.abs(bottom - (1180 - 20 - 32)) < 2, 'tablet cards fill the available height');
      assert.ok((await components.boundingBox()).width > phoneWidth, 'iPad expands the gallery');
      await capture('ipad-home');
      // The route exposes its controls while the slide transition is still running.
      const navigate = async (target) => {
        await use(target);
        await page.waitForTimeout(650);
      };
      await navigate(components);
      await navigate(control('Button'));
      await control('Medium Button').waitFor();
      await use(accessible('iPhone'));
      await afterFeedbackFrame();
      await control('Medium Button').waitFor();
      await control('Show variants').waitFor();
      await navigate(control('Back'));
      await control('Accordion').waitFor();
      await navigate(control('Back'));
      await navigate(card(/Try different themes/));
      await navigate(control('Lavender'));
      await navigate(control('Dark appearance'));
      await control('Light appearance').waitFor();
      await afterFeedbackFrame();
      await capture('themes-dark');
      await use(accessible('iPad'));
      await afterFeedbackFrame();
      await control('Light appearance').waitFor();
      await control('Lavender').waitFor();
      await capture('ipad-themes-dark');
      await use(accessible('iPhone'));
      await afterFeedbackFrame();
      await navigate(control('Back'));
      await navigate(card(/View components in action/));
      await control('Open Super App Paywall').waitFor();
      await navigate(control('Close showcases'));
      await components.waitFor();
      console.log(viewport.width + ' mobile preview passed');

      await page.goto(base);
      const back = accessible('Back to catalog');
      const appearance = accessible('Appearance');
      await use(accessible('Button').first());
      await visible('Variants and states').waitFor();
      const primary = accessible('primary');
      const disabled = accessible('Disabled');
      assert.equal(await disabled.isDisabled(), true);
      if (touch) {
        await back.waitFor();
        assert.equal(await accessible('Card').count(), 0, 'narrow detail replaces the catalog');
        await use(primary);
      } else {
        await accessible('Card').waitFor();
        assert.equal(await back.count(), 0, 'wide detail keeps the catalog visible');
        await page.mouse.move(0, 0);
        const box = await primary.boundingBox();
        assert.ok(box, 'Primary Button has a rendered bounding box');
        const centerX = Math.round(box.x + box.width / 2);
        const centerY = Math.round(box.y + box.height / 2);
        // Sample the fill away from the label, and a separate strip where the
        // keyboard focus outline paints. Neither clip includes other widgets.
        const fill = { x: Math.ceil(box.x) + 6, y: centerY - 4, width: 6, height: 8 };
        const edge = { x: centerX - 8, y: Math.floor(box.y), width: 16, height: 4 };
        await afterFeedbackFrame();
        const restingFill = await page.screenshot({ clip: fill });
        const restingEdge = await page.screenshot({ clip: edge });
        await primary.hover();
        await afterFeedbackFrame();
        assert.notDeepEqual(await page.screenshot({ clip: fill }), restingFill,
          'pointer hover visibly changes the Primary Button fill');
        await page.mouse.move(0, 0);
        await afterFeedbackFrame();
        assert.deepEqual(await page.screenshot({ clip: fill }), restingFill,
          'leaving the Primary Button restores its fill');
        await tabTo(primary, 'Primary Button');
        await afterFeedbackFrame();
        assert.notDeepEqual(await page.screenshot({ clip: edge }), restingEdge,
          'keyboard Tab visibly changes the Primary Button outline');
        assert.deepEqual(await page.screenshot({ clip: fill }), restingFill,
          'keyboard focus leaves the non-hovered fill unchanged');
        await page.keyboard.press('Enter');
      }
      await visible('Pressed: primary').waitFor();
      await capture('button-light');
      await use(accessible('Add item'));
      await visible('Pressed: Add item').waitFor();
      await use(primary);
      for (const mode of ['Dark', 'Light', 'System']) {
        await use(appearance);
        await use(page.getByRole('menuitem', { name: mode, exact: true }));
        await visible('Pressed: primary').waitFor();
        if (mode === 'Dark') await capture('button-dark');
      }
      if (touch) await use(back);
      console.log(`PASS Chrome ${viewport.width}×${viewport.height} Button catalog, activation and appearance`);
      await page.goto(base);
      await use(accessible('Profile form'));
      const save = accessible('Save profile');
      await save.waitFor();
      if (touch) { await back.waitFor(); }
      else { assert.equal(await back.count(), 0, 'wide catalog remains visible'); }
      await use(save);
      await visible('Enter your name.').waitFor();
      await visible('Choose a role.').waitFor();
      await capture('profile-invalid-light');
      await enter('Name *', 'Alex Rivera');
      await enter('Email *', 'alex@example.com');
      const trigger = page.getByRole('button', { name: /Role.*Select an option|Select an option/ }).first();
      const close = accessible('Close options');
      if (touch) {
        await use(trigger);
        await close.waitFor();
        await use(visible('Engineer'));
      } else {
        // Flutter Web's actionable semantics nodes take part in browser Tab
        // order, which can restart at the catalog after editing a text field.
        await tabTo(trigger, 'Select');
        await page.keyboard.press('Enter');
        await visible('Engineer').waitFor();
        assert.equal(await close.count(), 0, 'desktop uses anchored menu');
        await page.keyboard.press('Escape');
        await visible('Engineer').waitFor({ state: 'hidden' });
        await afterFeedbackFrame();
        await trigger.and(page.locator(':focus')).waitFor();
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
      await capture('profile-saved-dark');
      if (touch) {
        await use(back);
        await visible('Profile form').waitFor();
      }
      await page.goto(base);
      await use(accessible('Select').first());
      const selectControl = (label) => page.getByRole('group', { name: label, exact: true }).getByRole('button');
      const adaptive = selectControl('Adaptive interests');
      const dialog = selectControl('Dialog interests');
      const group = visible('Design');
      const motion = () => accessible('Motion Transitions and timing');
      const color = () => accessible('Color Palette and contrast');
      await openAppearance('Light');
      await use(adaptive);
      await group.waitFor();
      assert.equal(await close.count(), touch ? 1 : 0);
      await capture('adaptive-open-light');
      await use(motion());
      await use(color());
      await group.waitFor();
      await use(motion());
      await group.waitFor();
      if (touch) await use(close);
      else await page.keyboard.press('Escape');
      await group.waitFor({ state: 'hidden' });
      await adaptive.and(accessible('Color')).waitFor();
      if (!touch) {
        const roleTrigger = await selectControl('Adaptive role').boundingBox();
        assert.ok(roleTrigger, 'Adjacent Select trigger is laid out');
        await use(adaptive);
        await group.waitFor();
        // The role trigger is outside the anchored panel. Its very first
        // physical click must open its Select, even if the open route filters
        // the underlying controls from the browser accessibility tree.
        await page.mouse.click(roleTrigger.x + roleTrigger.width / 2,
          roleTrigger.y + roleTrigger.height / 2);
        await visible('Designer').waitFor();
        await group.waitFor({ state: 'hidden' });
        await page.keyboard.press('Escape');
        await visible('Designer').waitFor({ state: 'hidden' });
      }
      await openAppearance('Dark');
      await use(dialog);
      await group.waitFor();
      await close.waitFor();
      await use(motion());
      await use(color());
      await group.waitFor();
      await capture('dialog-dark');
      await use(close);
      await group.waitFor({ state: 'hidden' });
      await dialog.and(accessible('Motion and Color')).waitFor();
      console.log('PASS ' + viewport.width + ' adaptive multi-select, deselect, and explicit dialog');
      const chooseCatalogEntry = async (name) => {
        await page.goto(base);
        await accessible('Button').first().waitFor();
        const item = accessible(name).first();
        await page.mouse.move(120, viewport.height - 130);
        for (let step = 0; step < 14 && !(await item.isVisible()); step++) {
          await page.mouse.wheel(0, 230);
          await afterFeedbackFrame();
        }
        await use(item);
      };
      await chooseCatalogEntry('BottomSheet');
      await openAppearance('Light');
      await use(accessible('Open bottom sheet'));
      await visible('Edit playlist').waitFor();
      await accessible('Save playlist').waitFor();
      await afterFeedbackFrame();
      await capture('bottom-sheet-light');
      await use(accessible('Save playlist'));
      await visible('Playlist saved').waitFor();

      await chooseCatalogEntry('Dialog');
      await openAppearance('Dark');
      const openDialog = accessible('Open dialog');
      await use(openDialog);
      await visible('Publish draft?').waitFor();
      await afterFeedbackFrame();
      await capture('standalone-dialog-dark');
      if (touch) await use(accessible('Close publish dialog'));
      else await page.keyboard.press('Escape');
      await visible('Publish draft?').waitFor({ state: 'hidden' });
      await use(openDialog);
      await use(accessible('Publish'));
      await visible('Draft published').waitFor();
      console.log('PASS ' + viewport.width + ' BottomSheet typed result and Dialog cancel/publish');
      await chooseCatalogEntry('Popover');
      await openAppearance('Light');
      await use(accessible('Open near edge'));
      await visible('Workspace notes').waitFor();
      const panelTitle = await visible('Workspace notes').boundingBox();
      assert.ok(panelTitle && panelTitle.x >= 0 && panelTitle.x + panelTitle.width <= viewport.width);
      await afterFeedbackFrame();
      await capture('popover-anchored-light');
      if (touch) await use(accessible('Close'));
      else await page.keyboard.press('Escape');
      await visible('Workspace notes').waitFor({ state: 'hidden' });
      await openAppearance('Dark');
      await use(accessible('Open as sheet'));
      await visible('Workspace notes').waitFor();
      await afterFeedbackFrame();
      await capture('popover-sheet-dark');
      await use(accessible('Close'));
      await visible('Workspace notes').waitFor({ state: 'hidden' });

      await chooseCatalogEntry('Menu');
      await openAppearance('Light');
      const menuItem = (name) => page.getByRole('menuitem', { name, exact: true });
      await use(accessible('Open anchored menu'));
      await menuItem('Display density').waitFor();
      assert.equal(await menuItem('Archive').isDisabled(), true);
      await afterFeedbackFrame();
      await capture('menu-anchored-light');
      if (touch) await use(menuItem('Display density'));
      else {
        await tabTo(menuItem('Display density'), 'Display density');
        await page.keyboard.press('ArrowRight');
      }
      await use(menuItem('Compact'));
      await visible('Display density: Compact').waitFor();
      await openAppearance('Dark');
      await use(accessible('Open menu as sheet'));
      const copyLink = page.getByRole('menuitem', { name: /Copy link/ });
      await copyLink.waitFor();
      await afterFeedbackFrame();
      await capture('menu-sheet-dark');
      await use(copyLink);
      await visible('Last action: Copy link').waitFor();
      console.log('PASS ' + viewport.width + ' Menu grouped, nested and sheet actions');

      await chooseCatalogEntry('ControlField');
      await openAppearance('Light');
      const terms = page.getByRole('checkbox', { name: 'Accept the terms', exact: true });
      assert.equal(await terms.getAttribute('aria-checked'), 'false');
      await afterFeedbackFrame();
      await capture('control-field-error-light');
      if (touch) await use(terms);
      else {
        await tabTo(terms, 'Accept the terms');
        await page.keyboard.press('Space');
      }
      await terms.and(page.locator('[aria-checked="true"]')).waitFor();
      await openAppearance('Dark');
      await afterFeedbackFrame();
      await capture('control-field-checked-dark');
      console.log('PASS ' + viewport.width + ' Popover presentations and ControlField activation');
      await chooseCatalogEntry('Slider');
      // Flutter Web labels the semantics container; its native range input
      // carries the slider role and the formatted value.
      const slider = (name) => page.locator(`[aria-label="${name}"]`).getByRole('slider');
      const volume = slider('Volume');
      const lower = slider('Minimum comfort temperature');
      const upper = slider('Maximum comfort temperature');
      const expectSliderValue = (control, value) =>
        control.and(page.locator(`[aria-valuetext="${value}"]`)).waitFor();
      await expectSliderValue(volume, '45%');
      await expectSliderValue(lower, '18.5 °C');
      await expectSliderValue(upper, '23.5 °C');
      if (touch) {
        // The accessibility nodes track the real canvas thumbs. Tap the
        // track next to each thumb, so this checks coordinate-based touch.
        const tapPastThumb = async (control, dx) => {
          const box = await control.boundingBox();
          assert.ok(box, 'Slider thumb has a rendered position');
          await page.touchscreen.tap(box.x + box.width / 2 + dx, box.y + box.height / 2);
        };
        await tapPastThumb(volume, 14);
        await expectSliderValue(volume, '50%');
        await tapPastThumb(lower, -14);
        await expectSliderValue(lower, '18.0 °C');
        await expectSliderValue(upper, '23.5 °C');
        await tapPastThumb(upper, 14);
      } else {
        await tabTo(volume, 'Volume');
        await page.keyboard.press('ArrowRight');
        await expectSliderValue(volume, '50%');
        await tabTo(lower, 'Minimum comfort temperature');
        await page.keyboard.press('ArrowLeft');
        await expectSliderValue(lower, '18.0 °C');
        await expectSliderValue(upper, '23.5 °C');
        await tabTo(upper, 'Maximum comfort temperature');
        await page.keyboard.press('ArrowRight');
      }
      await expectSliderValue(upper, '24.0 °C');
      await expectSliderValue(lower, '18.0 °C');
      await capture('sliders-adjusted');
      console.log('PASS ' + viewport.width + ' single slider and both range endpoints');

      await chooseCatalogEntry('Tabs');
      await openAppearance('Light');
      const activity = page.getByRole('tab', { name: 'Activity', exact: true });
      await use(activity);
      await visible('Two teammates updated the project today.').waitFor();
      await page.getByRole('tab', { name: 'Activity', selected: true }).waitFor();
      await afterFeedbackFrame();
      await capture('tabs-active-light');
      await openAppearance('Dark');
      await afterFeedbackFrame();
      await capture('tabs-active-dark');

      await chooseCatalogEntry('Toast');
      for (const [kind, appearanceMode] of [['sheet', 'Light'], ['dialog', 'Dark']]) {
        await openAppearance(appearanceMode);
        const launch = accessible('Open verification ' + kind);
        await use(launch);
        const editor = page.getByRole('textbox', { name: /Verification code/ });
        await use(editor);
        await page.waitForFunction(() => {
          let element = document.activeElement;
          while (element?.shadowRoot?.activeElement) element = element.shadowRoot.activeElement;
          return element?.matches('input, textarea, [contenteditable=true]') &&
            element.getAttribute('name') === 'one-time-code';
        });
        await afterFeedbackFrame();
        await capture('code-editor-' + kind + '-' + appearanceMode.toLowerCase());
        await page.keyboard.insertText('123456');
        const feedback = page.getByLabel(/^Verification code accepted/)
          .or(page.getByText(/^Verification code accepted/)).first();
        const dismissVerification = accessible('Dismiss verification notification');
        await dismissVerification.waitFor();
        await feedback.waitFor();
        await afterFeedbackFrame();
        await capture('code-toast-' + kind + '-' + appearanceMode.toLowerCase());
        if (!touch && kind === 'dialog') {
          await page.keyboard.press('Alt+Shift+F8');
          const acknowledgement = accessible('Dismiss acknowledgement');
          await acknowledgement.waitFor();
          await feedback.waitFor({ state: 'hidden' });
          await page.keyboard.press('Alt+Shift+F9');
          await acknowledgement.waitFor({ state: 'hidden' });
          const editorStillFocused = await page.evaluate(() => {
            let element = document.activeElement;
            while (element?.shadowRoot?.activeElement) element = element.shadowRoot.activeElement;
            return element?.getAttribute('name') === 'one-time-code' && element.value === '123456';
          });
          assert.ok(editorStillFocused, 'Toast keyboard commands leave the dialog editor focused');
          // Verify continued native editing without another pointer focus.
          await page.keyboard.press('Backspace');
          await page.waitForFunction(() => {
            let element = document.activeElement;
            while (element?.shadowRoot?.activeElement) element = element.shadowRoot.activeElement;
            return element?.getAttribute('name') === 'one-time-code' && element.value === '12345';
          });
          await page.keyboard.insertText('6');
          await dismissVerification.waitFor();
          await page.keyboard.press('Alt+Shift+F9');
          await dismissVerification.waitFor({ state: 'hidden' });
        } else {
          await use(dismissVerification);
          await feedback.waitFor({ state: 'hidden' });
        }
        await editor.waitFor();
        await use(accessible('Close verification ' + kind));
        await launch.waitFor();
      }
      console.log('PASS ' + viewport.width + ' Tabs and code completion feedback over Sheet/Dialog');
      await chooseCatalogEntry('LinkButton');
      await openAppearance('Light');
      const guide = accessible('Open the guide');
      await afterFeedbackFrame();
      await capture('link-button-light');
      await openAppearance('Dark');
      await afterFeedbackFrame();
      await capture('link-button-dark');
      if (touch) await use(guide);
      else {
        await tabTo(guide, 'Open the guide');
        await page.keyboard.press('Enter');
      }
      await visible('Getting started').waitFor();
      await visible('The app opened this page from the LinkButton.').waitFor();
      if (screenshots) {
        for (const [demo, content] of [
          ['Card', 'Manage your name, email, and role.'],
          ['Surface', 'Default surface'],
        ]) {
          await page.goto(base);
          await use(accessible(demo).first());
          await visible(content).waitFor();
          for (const mode of ['Light', 'Dark']) {
            await openAppearance(mode);
            await afterFeedbackFrame();
            await capture(demo.toLowerCase() + '-' + mode.toLowerCase());
          }
        }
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
