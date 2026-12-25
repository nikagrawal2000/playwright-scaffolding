import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-hard-wait', () => {
    test('no-hard-wait', { tag: '@smoke' }, async ({ page }) => {
        await page.waitForTimeout(500);
        await expect(page).toHaveURL(/./);
    });
});
