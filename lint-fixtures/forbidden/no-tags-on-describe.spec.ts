import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-tags-on-describe', { tag: '@smoke' }, () => {
    test('no-tags-on-describe', { tag: '@smoke' }, async ({ page }) => {
        await expect(page).toHaveURL(/./);
    });
});
