import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-hardcoded-goto-url', () => {
    test('no-hardcoded-goto-url', { tag: '@smoke' }, async ({ page }) => {
        await page.goto('https://example.com');
        await expect(page).toHaveURL(/./);
    });
});
