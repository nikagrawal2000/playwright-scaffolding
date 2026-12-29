import { expect, test } from '@playwright/test';

test.describe('forbidden: no-playwright-test-import', () => {
    test('no-playwright-test-import', { tag: '@smoke' }, async ({ page }) => {
        await expect(page).toHaveURL(/./);
    });
});
