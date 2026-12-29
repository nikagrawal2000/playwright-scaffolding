import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-xpath', () => {
    test('no-xpath', { tag: '@smoke' }, async ({ page }) => {
        const div = page.locator('//div');
        await expect(div).toBeVisible();
        await expect(page).toHaveURL(/./);
    });
});
