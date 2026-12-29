import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-functional-tag', () => {
    test('no-functional-tag', { tag: '@functional' }, async ({ page }) => {
        await expect(page).toHaveURL(/./);
    });
});
